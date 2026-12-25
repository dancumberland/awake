#!/usr/bin/env bats
#
# Tests for `awake`.
#
# SAFETY: anything that could touch real system sleep state or ask for an admin
# password is STUBBED through a fake PATH dir created per-test. These tests
# never run the real `sudo`, never call the host's real `pmset`, and never
# modify the machine's SleepDisabled setting. `AWAKE_STATE_DIR` is redirected to
# a temp dir so the real ~/.cache/awake is never touched either.

setup() {
  AWAKE="${BATS_TEST_DIRNAME}/../bin/awake"

  # Per-test isolated state + stub dirs.
  export AWAKE_STATE_DIR="$BATS_TEST_TMPDIR/state"
  mkdir -p "$AWAKE_STATE_DIR"

  STUB_BIN="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$STUB_BIN"

  # The fake pmset keeps its pretend SleepDisabled value in a file; logs record
  # what got called so tests can assert on real-command avoidance.
  export PMSET_STATE_FILE="$BATS_TEST_TMPDIR/pmset_state"
  export GUARD_PIDS="$BATS_TEST_TMPDIR/guard_pids"
  export PMSET_LOG="$BATS_TEST_TMPDIR/pmset.log"
  export SUDO_LOG="$BATS_TEST_TMPDIR/sudo.log"
  export CAFFEINATE_LOG="$BATS_TEST_TMPDIR/caffeinate.log"
  export KILLALL_LOG="$BATS_TEST_TMPDIR/killall.log"
  export SAVER_STATE_FILE="$BATS_TEST_TMPDIR/saver_state"
  export AWAKE_LAUNCH_AGENTS_DIR="$BATS_TEST_TMPDIR/LaunchAgents"
  export LAUNCHCTL_LOG="$BATS_TEST_TMPDIR/launchctl.log"
  export DEFAULTS_LOG="$BATS_TEST_TMPDIR/defaults.log"
  echo 300 >"$SAVER_STATE_FILE"
  echo 0 >"$PMSET_STATE_FILE" # default: sleep NOT disabled

  # fake pmset — reads/writes PMSET_STATE_FILE only, never the real host.
  cat >"$STUB_BIN/pmset" <<'SH'
#!/bin/bash
echo "pmset $*" >>"$PMSET_LOG"
if [[ "$1" == "-g" ]]; then
  [[ "${FAKE_PMSET_SILENT:-0}" == 0 ]] || exit 1
  printf ' SleepDisabled\t\t%s\n' "$(cat "$PMSET_STATE_FILE" 2>/dev/null || echo 0)"
  exit 0
fi
if [[ "$1" == "-a" && "$2" == "disablesleep" ]]; then
  echo "$3" >"$PMSET_STATE_FILE"
  exit 0
fi
exit 0
SH

  # fake defaults — unlock tests never change the host's preferences.
  cat >"$STUB_BIN/defaults" <<'SH'
#!/bin/bash
echo "defaults $*" >>"$DEFAULTS_LOG"
[[ "$1" == "-currentHost" && "$3" == "com.apple.screensaver" && "$4" == "idleTime" ]] || exit 9
case "$2" in
read) [[ -f "$SAVER_STATE_FILE" ]] || exit 1; cat "$SAVER_STATE_FILE" ;;
write) [[ "${FAIL_SAVER_WRITE:-0}" == 0 ]] || exit 1; echo "$6" >"$SAVER_STATE_FILE" ;;
delete) rm -f "$SAVER_STATE_FILE" ;;
*) exit 9 ;;
esac
SH

  cat >"$STUB_BIN/launchctl" <<'SH'
#!/bin/bash
echo "launchctl $*" >>"$LAUNCHCTL_LOG"
[[ "${FAIL_RECOVERY:-0}" == 0 ]]
SH

  # fake sudo — logs the call, then runs the remaining command under the stub
  # PATH. The real sudo is never invoked and no password is ever requested.
  cat >"$STUB_BIN/sudo" <<'SH'
#!/bin/bash
echo "sudo $*" >>"$SUDO_LOG"
if [[ "$1" == -n && "${2:-}" == /Library/PrivilegedHelperTools/com.dancumberland.awake-lid ]]; then
  [[ "${FAKE_HELPER_READY:-0}" == 1 ]] || exit 1
  case "${3:-}" in
  status) echo "awake-lid-helper ${FAKE_HELPER_VERSION:-1.0.1}"; echo 'lease inactive'; exit 0 ;;
  start) echo 1 >"$PMSET_STATE_FILE"; touch "$PMSET_STATE_FILE.started"; /bin/sleep "${FAKE_HELPER_START_SECONDS:-0}"; exit 0 ;;
  stop) [[ "${FAKE_HELPER_STOP_FAILS:-0}" == 0 ]] || exit 1; echo 0 >"$PMSET_STATE_FILE"; exit 0 ;;
  esac
  exit 1
fi
if [[ "${FAKE_NO_PASSWORD:-0}" == 1 ]]; then exit 1; fi
[[ "$*" == "-n -v" ]] && exit 1 # no password typed lately, so the Mac would ask
if [[ "$1" == "-v" || "$1" == "-n" ]]; then
  shift || true
  [[ $# -eq 0 ]] && exit 0
fi
if [[ "$*" == *"awake-lid-guard"* ]]; then
  case "${FAKE_GUARD:-works}" in
  works) echo 1 >"$PMSET_STATE_FILE"; exit 0 ;;
  fails) exit 1 ;;
  real | slow) # run the real one, with these stand-ins
    echo $$ >>"$GUARD_PIDS"
    if [[ "$FAKE_GUARD" == slow ]]; then /bin/sleep 0.8; fi
    ;;
  esac
fi
exec "$@"
SH

  # fake pgrep / pkill / ps: the real search with the real pattern, but only among
  # this test's own guards, so nothing else on the Mac is found or signalled.
  cat >"$STUB_BIN/pgrep" <<'SH'
#!/bin/bash
found=1
for p in $(/usr/bin/pgrep "$@"); do
  if grep -qx "$p" "$GUARD_PIDS" 2>/dev/null; then echo "$p"; found=0; fi
done
exit "$found"
SH
  cat >"$STUB_BIN/pkill" <<'SH'
#!/bin/bash
signal=-TERM
if [[ "$1" == -KILL ]]; then signal=-KILL; shift; fi
own=$(pgrep "$@") || exit 1
kill "$signal" $own
SH
  cat >"$STUB_BIN/ps" <<'SH'
#!/bin/bash
[[ "$*" == "-axww -o command=" ]] || exec /bin/ps "$@"
[[ -f "$GUARD_PIDS" ]] || exit 0
/bin/ps -ww -o command= -p "$(paste -sd, "$GUARD_PIDS")"
exit 0
SH
  # fake caffeinate / killall: nothing real is launched or signalled.
  cat >"$STUB_BIN/caffeinate" <<'SH'
#!/bin/bash
echo "caffeinate $*" >>"$CAFFEINATE_LOG"
if [[ "${KEEP_CAFFEINATE:-0}" == 1 ]]; then exec sleep 60; fi
exit 0
SH
  cat >"$STUB_BIN/killall" <<'SH'
#!/bin/bash
echo "killall $*" >>"$KILLALL_LOG"
exit 0
SH

  chmod +x "$STUB_BIN"/*
  export PATH="$STUB_BIN:$PATH"
  stub_lid open # a laptop, unless a test says otherwise
}

# --- Bug 1: `awake off` restores sleep from LIVE state, not the lid file ---

@test "off restores SleepDisabled to 0 even when no lid file is tracked" {
  echo 1 >"$PMSET_STATE_FILE" # system is stuck disabled (post-reboot ghost)
  # deliberately NO pid/until/lid files exist

  run "$AWAKE" off
  [ "$status" -eq 0 ]
  [[ "$output" == *"Caffeine off"* ]] || return 1

  # live state was actually restored, via the stubbed sudo pmset
  [ "$(cat "$PMSET_STATE_FILE")" -eq 0 ]
  grep -q 'awake-lid-release' "$SUDO_LOG"
  grep -q 'pmset -a disablesleep 0' "$PMSET_LOG"
}

@test "off is password-free when sleep is not disabled" {
  echo 0 >"$PMSET_STATE_FILE"

  run "$AWAKE" off
  [ "$status" -eq 0 ]
  [[ "$output" == *"Caffeine off"* ]] || return 1

  # nothing needed restoring, so sudo was never reached at all
  [ ! -f "$SUDO_LOG" ]
}

# --- stale-state self-healing ---

@test "stale dead-PID session is cleaned up before status" {
  deadpid=$(bash -c 'echo $$') # this subshell has already exited -> pid is dead
  printf '%s %s\n' "$deadpid" 3600 >"$AWAKE_STATE_DIR/pid"
  echo "$(($(date +%s) + 3600))" >"$AWAKE_STATE_DIR/until"

  run "$AWAKE" status
  [ "$status" -eq 0 ]
  [[ "$output" == *"Not currently caffeinated"* ]] || return 1
  [ ! -f "$AWAKE_STATE_DIR/pid" ]
  [ ! -f "$AWAKE_STATE_DIR/until" ]
}

@test "expired-timer session is cleaned up before status" {
  livepid=$$ # a definitely-alive pid, but the timer is in the past
  printf '%s %s\n' "$livepid" 3600 >"$AWAKE_STATE_DIR/pid"
  echo "$(($(date +%s) - 60))" >"$AWAKE_STATE_DIR/until"

  run "$AWAKE" status
  [ "$status" -eq 0 ]
  [[ "$output" == *"Not currently caffeinated"* ]] || return 1
  [ ! -f "$AWAKE_STATE_DIR/pid" ]
  [ ! -f "$AWAKE_STATE_DIR/until" ]
}

# --- status truth-telling ---

@test "status reports not caffeinated on a clean slate" {
  run "$AWAKE" status
  [ "$status" -eq 0 ]
  [[ "$output" == *"Not currently caffeinated"* ]] || return 1
}

@test "status warns when sleep is disabled but nothing is tracked" {
  echo 1 >"$PMSET_STATE_FILE"

  run "$AWAKE" status
  [ "$status" -eq 0 ]
  [[ "$output" == *"Not currently caffeinated"* ]] || return 1
  [[ "$output" == *"sleep is still turned off for this Mac"* ]] || return 1
}

@test "status reports a live tracked session" {
  livepid=$$
  printf '%s %s\n' "$livepid" 3600 >"$AWAKE_STATE_DIR/pid"
  echo "$(($(date +%s) + 3600))" >"$AWAKE_STATE_DIR/until"

  run "$AWAKE" status
  [ "$status" -eq 0 ]
  [[ "$output" == *"Awake for"* ]] || return 1
}

# --- the lid, covered by default ---

@test "plain awake covers the closed lid and records the built-in mic for recovery" {
  stub_mic present
  run "$AWAKE" 1
  [ "$status" -eq 0 ]
  [[ "$output" == *"You can close the lid"* ]] || return 1
  [[ "$output" == *"out of a bag"* ]] || return 1
  [[ "$output" == *"awake setup"* ]] || return 1
  for _ in {1..20}; do
    [[ -f "$CAFFEINATE_LOG" ]] && break
    sleep 0.05
  done
  grep -q 'caffeinate -dimsu -t 3600' "$CAFFEINATE_LOG"
  grep -q 'sudo -v' "$SUDO_LOG"
  grep -q 'awake-lid-guard 3600 1' "$SUDO_LOG"
  [ -f "$AWAKE_STATE_DIR/lid" ]
  [ -f "$AWAKE_STATE_DIR/mic" ]
}

@test "old mode arguments are rejected so the obsolete mic mode stays removed" {
  run "$AWAKE" mic 1
  [ "$status" -ne 0 ]
  [[ "$output" == *"positive number"* ]] || return 1
}

@test "status identifies a live lid-close session" {
  livepid=$$
  printf '%s %s\n' "$livepid" 3600 >"$AWAKE_STATE_DIR/pid"
  echo "$(($(date +%s) + 3600))" >"$AWAKE_STATE_DIR/until"
  echo 1 >"$AWAKE_STATE_DIR/lid"
  echo 1 >"$PMSET_STATE_FILE"

  run "$AWAKE" status
  [ "$status" -eq 0 ]
  [[ "$output" == *"You can close the lid"* ]] || return 1

  # The marker is still there, but something turned normal sleep back on.
  echo 0 >"$PMSET_STATE_FILE"
  run "$AWAKE" status
  [ "$status" -eq 0 ]
  [[ "$output" != *"You can close the lid"* ]] || return 1
  [[ "$output" == *"Keep the lid open"* ]] || return 1
  [[ "$output" == *"Something turned normal sleep back on"* ]] || return 1
}

# --- help / version ---

@test "--version prints the version and exits 0" {
  run "$AWAKE" --version
  [ "$status" -eq 0 ]
  [[ "$output" == *"awake 5.0.0"* ]] || return 1
}

@test "-h prints help and exits 0" {
  run "$AWAKE" -h
  [ "$status" -eq 0 ]
  [[ "$output" == *"keep this Mac awake, with the lid open or closed"* ]] || return 1
}

@test "--help and help aliases exit 0" {
  run "$AWAKE" --help
  [ "$status" -eq 0 ]
  run "$AWAKE" help
  [ "$status" -eq 0 ]
}

# --- input validation (preserve existing behavior) ---

@test "non-numeric hours is rejected" {
  run "$AWAKE" abc
  [ "$status" -ne 0 ]
  [[ "$output" == *"positive number"* ]] || return 1
}

@test "negative hours is rejected" {
  run "$AWAKE" -3
  [ "$status" -ne 0 ]
  [[ "$output" == *"positive number"* ]] || return 1
}

@test "zero hours (0.0) is rejected" {
  run "$AWAKE" 0.0
  [ "$status" -ne 0 ]
  [[ "$output" == *"positive number"* ]] || return 1
}

# --- platform guard ---

@test "non-macOS platform is refused" {
  cat >"$STUB_BIN/uname" <<'SH'
#!/bin/bash
echo Linux
SH
  chmod +x "$STUB_BIN/uname"

  run "$AWAKE" status
  [ "$status" -ne 0 ]
  [[ "$output" == *"only works on macOS"* ]] || return 1
}

# --- built-in mic recovery notice ---
#
# Helpers write stub `system_profiler` / `ioreg` into the per-test PATH dir, so
# these never read the host's real audio devices or lid state.

stub_mic() { # stub_mic present|absent
  if [[ "$1" == "present" ]]; then
    cat >"$STUB_BIN/system_profiler" <<'SH'
#!/bin/bash
cat <<'JSON'
{
  "SPAudioDataType" : [
    {
      "_items" : [
        {
          "_name" : "MacBook Pro Microphone",
          "coreaudio_device_input" : 1,
          "coreaudio_device_transport" : "coreaudio_device_type_builtin"
        }
      ]
    }
  ]
}
JSON
SH
  else
    cat >"$STUB_BIN/system_profiler" <<'SH'
#!/bin/bash
cat <<'JSON'
{
  "SPAudioDataType" : [
    {
      "_items" : [
        {
          "_name" : "MacBook Pro Speakers",
          "coreaudio_device_output" : 2,
          "coreaudio_device_transport" : "coreaudio_device_type_builtin"
        },
        {
          "_name" : "ZoomAudioDevice",
          "coreaudio_device_input" : 2,
          "coreaudio_device_transport" : "coreaudio_device_type_virtual"
        }
      ]
    }
  ]
}
JSON
SH
  fi
  chmod +x "$STUB_BIN/system_profiler"
}

stub_lid() { # stub_lid open|closed|none
  local state=No
  if [[ "$1" == none ]]; then
    printf '#!/bin/bash\nexit 0\n' >"$STUB_BIN/ioreg"
    chmod +x "$STUB_BIN/ioreg"
    return
  fi
  [[ "$1" == "closed" ]] && state=Yes
  cat >"$STUB_BIN/ioreg" <<SH
#!/bin/bash
echo '    |   "AppleClamshellState" = $state'
SH
  chmod +x "$STUB_BIN/ioreg"
}

stub_lid_close_then_open() {
  export LID_SEQUENCE_FILE="$BATS_TEST_TMPDIR/lid_sequence"
  echo 0 >"$LID_SEQUENCE_FILE"
  cat >"$STUB_BIN/ioreg" <<'SH'
#!/bin/bash
n=$(cat "$LID_SEQUENCE_FILE")
if [[ "$n" -eq 0 ]]; then
  echo '    |   "AppleClamshellState" = Yes'
else
  echo '    |   "AppleClamshellState" = No'
fi
echo $((n + 1)) >"$LID_SEQUENCE_FILE"
SH
  chmod +x "$STUB_BIN/ioreg"
}

stub_guard_clock() {
  export DATE_SEQUENCE_FILE="$BATS_TEST_TMPDIR/date_sequence"
  echo 99 >"$DATE_SEQUENCE_FILE"
  cat >"$STUB_BIN/date" <<'SH'
#!/bin/bash
if [[ "$1" == "+%s" ]]; then
  n=$(cat "$DATE_SEQUENCE_FILE")
  n=$((n + 1))
  echo "$n" >"$DATE_SEQUENCE_FILE"
  echo "$n"
else
  /bin/date "$@"
fi
SH
  chmod +x "$STUB_BIN/date"
}

@test "lid guard restores a missing built-in mic automatically after reopen" {
  stub_mic absent
  stub_lid_close_then_open
  stub_guard_clock

  run env AWAKE_LID_POLL_SECONDS=0 AWAKE_MIC_GRACE_SECONDS=0 "$AWAKE" awake-lid-guard 3 1
  [ "$status" -eq 0 ]
  grep -q 'killall coreaudiod' "$KILLALL_LOG"
  grep -q 'pmset -a disablesleep 1' "$PMSET_LOG"
  grep -q 'pmset -a disablesleep 0' "$PMSET_LOG"
}

@test "mic recovery leaves the audio service alone when the mic returns normally" {
  stub_mic present
  stub_lid open

  run env AWAKE_MIC_GRACE_SECONDS=0 "$AWAKE" awake-mic-recover 1
  [ "$status" -eq 0 ]
  [ ! -f "$KILLALL_LOG" ]
}

@test "off warns when the built-in mic did not come back" {
  echo 1 >"$AWAKE_STATE_DIR/mic" # a built-in mic existed when the session began
  stub_mic absent
  stub_lid open

  run "$AWAKE" off
  [ "$status" -eq 0 ]
  [[ "$output" == *"built-in microphone hasn't come back"* ]] || return 1
  [[ "$output" == *"sudo killall coreaudiod"* ]] || return 1

  # awake reports the fix, it does not run it
  [ ! -f "$SUDO_LOG" ] || ! grep -q 'killall' "$SUDO_LOG"
  # marker cleared so the next session starts clean
  [ ! -f "$AWAKE_STATE_DIR/mic" ]
}

@test "off stays quiet when the mic came back" {
  echo 1 >"$AWAKE_STATE_DIR/mic"
  stub_mic present
  stub_lid open

  run "$AWAKE" off
  [ "$status" -eq 0 ]
  [[ "$output" != *"microphone"* ]] || return 1
}

@test "no mic warning on a Mac that never had a built-in mic" {
  # no mic marker was ever written, because none was found at session start
  stub_mic absent
  stub_lid open

  run "$AWAKE" off
  [ "$status" -eq 0 ]
  [[ "$output" != *"microphone"* ]] || return 1
}

@test "no mic warning while the lid is still closed" {
  echo 1 >"$AWAKE_STATE_DIR/mic"
  stub_mic absent
  stub_lid closed # mic is SUPPOSED to be off right now

  run "$AWAKE" off
  [ "$status" -eq 0 ]
  [[ "$output" != *"microphone"* ]] || return 1
}

@test "status warns after a session expired on its own and the mic is gone" {
  echo 1 >"$AWAKE_STATE_DIR/mic"
  stub_mic absent
  stub_lid open

  run "$AWAKE" status
  [ "$status" -eq 0 ]
  [[ "$output" == *"Not currently caffeinated"* ]] || return 1
  [[ "$output" == *"sudo killall coreaudiod"* ]] || return 1
  # status is read-only: the marker survives so a later `off` still reports it
  [ -f "$AWAKE_STATE_DIR/mic" ]
}


# --- timed idle-lock prevention ---

teardown() {
  if [[ -f "$GUARD_PIDS" ]]; then while read -r p; do kill -KILL "$p" 2>/dev/null || true; done <"$GUARD_PIDS"; fi
  # All recorded workers belong to this test, with isolated state and PATH.
  if [[ -f "$AWAKE_STATE_DIR/unlock/pid" ]]; then
    kill -TERM "$(cat "$AWAKE_STATE_DIR/unlock/pid")" 2>/dev/null || true
  fi
  if [[ -f "$AWAKE_STATE_DIR/pid" ]]; then
    read -r p _ <"$AWAKE_STATE_DIR/pid"
    if [[ "$(ps -p "$p" -o command= 2>/dev/null)" == "sleep 60" ]]; then
      kill "$p" 2>/dev/null || true
    fi
  fi
}

@test "unlock pauses the screen saver and off restores the original timeout" {
  export KEEP_CAFFEINATE=1
  stub_mic absent
  run "$AWAKE" 1 unlock
  [ "$status" -eq 0 ]
  [[ "$output" == *"won't lock itself"* ]] || return 1
  [ "$(cat "$SAVER_STATE_FILE")" = 0 ]
  run "$AWAKE" status
  [[ "$output" == *"won't lock itself"* ]] || return 1
  run "$AWAKE" off
  [ "$status" -eq 0 ]
  [ "$(cat "$SAVER_STATE_FILE")" = 300 ]
  [ ! -d "$AWAKE_STATE_DIR/unlock" ]
  if grep -q 'askForPassword' "$DEFAULTS_LOG"; then return 1; fi
}

@test "interactive prompt explains hours and accepts 1 unlock" {
  export KEEP_CAFFEINATE=1
  stub_mic absent
  run bash -c 'printf "1 unlock\n" | "$1"' _ "$AWAKE"
  [ "$status" -eq 0 ]
  [[ "$output" == *".5 = 30 minutes"* ]] || return 1
  [[ "$output" == *"1 unlock"* ]] || return 1
  [ "$(cat "$SAVER_STATE_FILE")" = 0 ]
  run "$AWAKE" off
  [ "$status" -eq 0 ]
}

@test "awake unlock prompts for hours" {
  export KEEP_CAFFEINATE=1
  stub_mic absent
  run bash -c 'printf ".5\n" | "$1" unlock' _ "$AWAKE"
  [ "$status" -eq 0 ]
  [[ "$output" == *"won't lock itself"* ]] || return 1
  run "$AWAKE" off
  [ "$status" -eq 0 ]
}

@test "normal awake does not change screen-saver preferences" {
  stub_mic absent
  run "$AWAKE" 1
  [ "$status" -eq 0 ]
  [ ! -f "$DEFAULTS_LOG" ]
}

@test "replacing unlock mode with normal mode restores the timeout first" {
  export KEEP_CAFFEINATE=1
  stub_mic absent
  run "$AWAKE" 1 unlock
  [ "$status" -eq 0 ]
  run "$AWAKE" 1
  [ "$status" -eq 0 ]
  [ "$(cat "$SAVER_STATE_FILE")" = 300 ]
}

@test "guard restores an absent screen-saver key when the timer expires" {
  rm -f "$SAVER_STATE_FILE"
  mkdir "$AWAKE_STATE_DIR/unlock"
  echo absent >"$AWAKE_STATE_DIR/unlock/original"
  touch "$AWAKE_STATE_DIR/unlock/supervised"
  run "$AWAKE" awake-unlock-guard "$(date +%s)" "$$"
  [ "$status" -eq 0 ]
  [ ! -f "$SAVER_STATE_FILE" ]
  [ -f "$AWAKE_STATE_DIR/unlock/restored" ]
}

@test "guard restores settings if the caffeinate worker crashes" {
  mkdir "$AWAKE_STATE_DIR/unlock"
  echo 600 >"$AWAKE_STATE_DIR/unlock/original"
  touch "$AWAKE_STATE_DIR/unlock/supervised"
  deadpid=$(bash -c 'echo $$')
  run "$AWAKE" awake-unlock-guard "$(($(date +%s) + 60))" "$deadpid"
  [ "$status" -eq 0 ]
  [ "$(cat "$SAVER_STATE_FILE")" = 600 ]
}

@test "off recovers a killed guard without its exit trap" {
  mkdir "$AWAKE_STATE_DIR/unlock"
  echo 300 >"$AWAKE_STATE_DIR/unlock/original"
  echo 99999999 >"$AWAKE_STATE_DIR/unlock/pid"
  echo 0 >"$SAVER_STATE_FILE"
  run "$AWAKE" off
  [ "$status" -eq 0 ]
  [ "$(cat "$SAVER_STATE_FILE")" = 300 ]
}

@test "recovery preserves a user timeout change made during the session" {
  mkdir "$AWAKE_STATE_DIR/unlock"
  echo 300 >"$AWAKE_STATE_DIR/unlock/original"
  echo 900 >"$SAVER_STATE_FILE"
  run "$AWAKE" off
  [ "$status" -eq 0 ]
  [ "$(cat "$SAVER_STATE_FILE")" = 900 ]
}

@test "unlock fails visibly if macOS refuses its preference write" {
  export KEEP_CAFFEINATE=1 FAIL_SAVER_WRITE=1
  stub_mic absent
  run "$AWAKE" 1 unlock
  [ "$status" -ne 0 ]
  [[ "$output" == *"unlock couldn't start"* ]] || return 1
  [ "$(cat "$SAVER_STATE_FILE")" = 300 ]
}

@test "invalid extra arguments cannot enable unlock or stop the current session" {
  run "$AWAKE" 1 unlock extra
  [ "$status" -ne 0 ]
  [ ! -f "$DEFAULTS_LOG" ]
  [ ! -f "$SUDO_LOG" ]
}


@test "empty interactive input is rejected without changing preferences" {
  run bash -c 'printf "\n" | "$1"' _ "$AWAKE"
  [ "$status" -ne 0 ]
  [ ! -f "$DEFAULTS_LOG" ]
  [ ! -f "$SUDO_LOG" ]
}

@test "off refuses trailing arguments" {
  run "$AWAKE" off unlock
  [ "$status" -ne 0 ]
  [ ! -f "$SUDO_LOG" ]
}

@test "restoration failure retains recovery state and off retries successfully" {
  mkdir "$AWAKE_STATE_DIR/unlock"
  echo 300 >"$AWAKE_STATE_DIR/unlock/original"
  echo 0 >"$SAVER_STATE_FILE"
  export FAIL_SAVER_WRITE=1
  run "$AWAKE" off
  [ "$status" -ne 0 ]
  [[ "$output" == *"couldn't put your screen saver setting back"* ]] || return 1
  [ -f "$AWAKE_STATE_DIR/unlock/original" ]
  export FAIL_SAVER_WRITE=0
  run "$AWAKE" off
  [ "$status" -eq 0 ]
  [ "$(cat "$SAVER_STATE_FILE")" = 300 ]
  [ ! -d "$AWAKE_STATE_DIR/unlock" ]
}


@test "unlock refuses to change preferences without independent recovery" {
  export KEEP_CAFFEINATE=1 FAIL_RECOVERY=1
  stub_mic absent
  run "$AWAKE" 1 unlock
  [ "$status" -ne 0 ]
  [ "$(cat "$SAVER_STATE_FILE")" = 300 ]
  if grep -q 'write com.apple.screensaver idleTime -int 0' "$DEFAULTS_LOG"; then return 1; fi
}

@test "independent recovery restores a dead guard and removes its job" {
  mkdir "$AWAKE_STATE_DIR/unlock"
  echo 300 >"$AWAKE_STATE_DIR/unlock/original"
  echo 99999999 >"$AWAKE_STATE_DIR/unlock/pid"
  echo 0 >"$SAVER_STATE_FILE"
  run "$AWAKE" awake-unlock-recovery
  [ "$status" -eq 0 ]
  [ "$(cat "$SAVER_STATE_FILE")" = 300 ]
  [ ! -d "$AWAKE_STATE_DIR/unlock" ]
  grep -q 'bootout' "$LAUNCHCTL_LOG"
}


@test "open never calls sudo and leaves lid sleep alone" {
  run "$AWAKE" 1 open
  [ "$status" -eq 0 ]
  [[ "$output" == *"Keep the lid open"* ]] || return 1
  [ ! -f "$SUDO_LOG" ]
  [ ! -f "$AWAKE_STATE_DIR/lid" ]
}

@test "typing lid does the same thing as leaving it out" {
  stub_mic absent
  run "$AWAKE" 1 lid
  [ "$status" -eq 0 ]
  [[ "$output" == *"You can close the lid"* ]] || return 1
  grep -q 'awake-lid-guard 3600 0' "$SUDO_LOG"
}

@test "lid and open can't be used together" {
  run "$AWAKE" 1 lid open
  [ "$status" -ne 0 ]
  [[ "$output" == *"only once"* ]] || return 1
  [ ! -f "$SUDO_LOG" ]
}

@test "a Mac without a lid is never asked for a password" {
  stub_lid none
  for word in "" lid; do
    run "$AWAKE" 1 $word
    [ "$status" -eq 0 ]
    [[ "$output" == *"stay awake for 1h"* ]] || return 1
    [[ "$output" != *"lid"* ]] || return 1
    [ ! -f "$SUDO_LOG" ]
  done
}

@test "without a password, awake still starts and says to keep the lid open" {
  export FAKE_NO_PASSWORD=1
  run "$AWAKE" 1
  [ "$status" -eq 0 ]
  [[ "$output" == *"If you close the lid, your Mac goes to sleep"* ]] || return 1
  [[ "$output" == *"Keep the lid open"* ]] || return 1
  [[ "$output" != *"You can close the lid."* ]] || return 1
  [ ! -f "$AWAKE_STATE_DIR/lid" ]
  [ "$(cat "$PMSET_STATE_FILE")" = 0 ]
}

@test "unlock with open never calls sudo on start or off" {
  export KEEP_CAFFEINATE=1
  run "$AWAKE" 1 unlock open
  [ "$status" -eq 0 ]
  [ ! -f "$SUDO_LOG" ]
  run "$AWAKE" off
  [ "$status" -eq 0 ]
  [ ! -f "$SUDO_LOG" ]
}

@test "interactive open never calls sudo" {
  run bash -c 'printf "1 open\n" | "$1"' _ "$AWAKE"
  [ "$status" -eq 0 ]
  [ ! -f "$SUDO_LOG" ]
}

@test "unlock covers the lid too" {
  export KEEP_CAFFEINATE=1
  stub_mic absent
  run "$AWAKE" 1 unlock
  [ "$status" -eq 0 ]
  [[ "$output" == *"You can close the lid"* ]] || return 1
  [[ "$output" == *"won't lock itself"* ]] || return 1
  grep -q 'sudo -v' "$SUDO_LOG"
  run "$AWAKE" off
  [ "$status" -eq 0 ]
}

@test "pre-existing privileged sleep override fails without prompting" {
  echo 1 >"$PMSET_STATE_FILE"
  run "$AWAKE" 1 unlock open
  [ "$status" -ne 0 ]
  [[ "$output" == *"Type awake off"* ]] || return 1
  [ ! -f "$SUDO_LOG" ]
  [ "$(cat "$PMSET_STATE_FILE")" = 1 ]
  [ ! -f "$DEFAULTS_LOG" ]
}


@test "after the setup, plain awake covers the lid without authenticating" {
  export FAKE_HELPER_READY=1 KEEP_CAFFEINATE=1
  stub_mic absent
  run "$AWAKE" 1 unlock
  [ "$status" -eq 0 ]
  [[ "$output" == *"You can close the lid"* ]] || return 1
  [[ "$output" != *"password"* ]] || return 1
  grep -q 'awake-lid start 3600 0' "$SUDO_LOG"
  if grep -q 'sudo -v' "$SUDO_LOG"; then return 1; fi
  run "$AWAKE" off
  [ "$status" -eq 0 ]
  [ "$(cat "$PMSET_STATE_FILE")" = 0 ]
  if grep -q 'sudo -v' "$SUDO_LOG"; then return 1; fi
}

@test "setup says so when the helper on this Mac is from an older version" {
  export FAKE_HELPER_READY=1
  run "$AWAKE" setup
  [ "$status" -eq 0 ]
  [[ "$output" == *"setup is already done"* ]] || return 1
  export FAKE_HELPER_VERSION=1.0.0
  run "$AWAKE" setup
  [ "$status" -ne 0 ]
  [[ "$output" == *"older version"*"awake uninstall-helper"* ]] || return 1
  if grep -q 'setup-lid-helper.sh' "$SUDO_LOG"; then return 1; fi
}

@test "helper duration limit rejects before changing state" {
  export FAKE_HELPER_READY=1
  run "$AWAKE" 25
  [ "$status" -ne 0 ]
  [[ "$output" == *"up to 24 hours"*"open"* ]] || return 1
  [ "$(cat "$PMSET_STATE_FILE")" = 0 ]
  if grep -q 'awake-lid start' "$SUDO_LOG"; then return 1; fi
  run "$AWAKE" 25 open
  [ "$status" -eq 0 ]
}

@test "awake never says the lid can close when sleep wouldn't turn off" {
  export FAKE_GUARD=fails
  run "$AWAKE" 1
  [ "$status" -eq 0 ]
  [[ "$output" == *"couldn't change the sleep setting"* ]] || return 1
  [[ "$output" == *"Keep the lid open"* ]] || return 1
  [[ "$output" != *"You can close the lid"* ]] || return 1
  [ ! -f "$AWAKE_STATE_DIR/lid" ]
  [ "$(cat "$PMSET_STATE_FILE")" = 0 ]
}

@test "starting again waits for the old guard, so the lid stays covered" {
  export FAKE_GUARD=real KEEP_CAFFEINATE=1 AWAKE_LID_POLL_SECONDS=2 # slow to leave
  stub_mic present
  for hours in 1 2 3; do
    run "$AWAKE" "$hours"
    [ "$status" -eq 0 ]
    [[ "$output" == *"You can close the lid"* ]] || return 1
    sleep 0.4
  done
  sleep 2.5 # long enough for an old guard to finish, and turn sleep back on
  [ "$(cat "$PMSET_STATE_FILE")" = 1 ]
  run "$AWAKE" off
  [ "$status" -eq 0 ]
  [ "$(cat "$PMSET_STATE_FILE")" = 0 ]
  while read -r p; do
    if kill -0 "$p" 2>/dev/null; then return 1; fi
  done <"$GUARD_PIDS"
}

@test "off and then on again right away keeps the lid covered" {
  export FAKE_GUARD=real KEEP_CAFFEINATE=1 AWAKE_LID_POLL_SECONDS=2
  run "$AWAKE" 1
  [ "$status" -eq 0 ]
  sleep 0.4
  run "$AWAKE" off
  [ "$status" -eq 0 ]
  run "$AWAKE" 1
  [ "$status" -eq 0 ]
  sleep 2.5
  [ "$(cat "$PMSET_STATE_FILE")" = 1 ]
  run "$AWAKE" off
  [ "$(cat "$PMSET_STATE_FILE")" = 0 ]
}

@test "a refused password leaves an earlier run alone" {
  export KEEP_CAFFEINATE=1
  run "$AWAKE" 8 unlock
  [ "$status" -eq 0 ]
  before=$(cat "$AWAKE_STATE_DIR/pid" "$AWAKE_STATE_DIR/until")
  export FAKE_NO_PASSWORD=1
  run "$AWAKE" 1
  [ "$status" -ne 0 ]
  [[ "$output" == *"nothing changed"* ]] || return 1
  [ "$(cat "$AWAKE_STATE_DIR/pid" "$AWAKE_STATE_DIR/until")" = "$before" ]
  [ "$(cat "$PMSET_STATE_FILE")" = 1 ]
  [ "$(cat "$SAVER_STATE_FILE")" = 0 ]
  unset FAKE_NO_PASSWORD
  run "$AWAKE" off
  [ "$status" -eq 0 ]
}

@test "when unlock can't start, sleep comes back too" {
  export FAKE_GUARD=slow # unlock fails before the guard has turned sleep off
  echo 300.5 >"$SAVER_STATE_FILE"
  run "$AWAKE" 1 unlock
  [ "$status" -ne 0 ]
  [[ "$output" == *"unlock couldn't start"* ]] || return 1
  sleep 1.5
  [ "$(cat "$PMSET_STATE_FILE")" = 0 ]
  [ "$(cat "$SAVER_STATE_FILE")" = 300.5 ]
}

@test "when something else turned sleep off, awake says how to turn it back on" {
  export FAKE_HELPER_READY=1 FAKE_HELPER_STOP_FAILS=1 KEEP_CAFFEINATE=1
  run "$AWAKE" 2 open
  [ "$status" -eq 0 ]
  before=$(cat "$AWAKE_STATE_DIR/pid")
  echo 1 >"$PMSET_STATE_FILE"
  run "$AWAKE" 1
  [ "$status" -ne 0 ]
  [[ "$output" == *"sudo pmset -a disablesleep 0"* ]] || return 1
  [ "$(cat "$AWAKE_STATE_DIR/pid")" = "$before" ]
}

no_guard_left() {
  local p
  while read -r p; do
    if kill -0 "$p" 2>/dev/null; then return 1; fi
  done <"$GUARD_PIDS"
}

@test "off stops the guard even if something else already turned sleep back on" {
  export FAKE_GUARD=real KEEP_CAFFEINATE=1 AWAKE_LID_POLL_SECONDS=2
  run "$AWAKE" 1
  [ "$status" -eq 0 ]
  echo 0 >"$PMSET_STATE_FILE"
  run "$AWAKE" off
  [ "$status" -eq 0 ]
  no_guard_left
  run "$AWAKE" 1
  [ "$status" -eq 0 ]
  sleep 2.5 # long enough for an old guard to leave, and turn sleep back on
  [ "$(cat "$PMSET_STATE_FILE")" = 1 ]
  run "$AWAKE" off
  [ "$status" -eq 0 ]
}

@test "a guard that's still going stops a start that can't ask for the password" {
  export FAKE_GUARD=real KEEP_CAFFEINATE=1 AWAKE_LID_POLL_SECONDS=2
  run "$AWAKE" 1
  [ "$status" -eq 0 ]
  echo 0 >"$PMSET_STATE_FILE"
  run "$AWAKE" 1 open
  [ "$status" -ne 0 ]
  [[ "$output" == *"an earlier run is still on"* ]] || return 1
  export FAKE_NO_PASSWORD=1
  run "$AWAKE" 1
  [ "$status" -ne 0 ]
  [[ "$output" == *"nothing changed"* ]] || return 1
  run "$AWAKE" off
  [ "$status" -ne 0 ]
  [[ "$output" == *"An earlier run is still on"* ]] || return 1
  unset FAKE_NO_PASSWORD
  run "$AWAKE" off
  [ "$status" -eq 0 ]
}

@test "off finds the guard when awake was started through a link with another name" {
  export FAKE_GUARD=real KEEP_CAFFEINATE=1
  ln -s "$(cd "$BATS_TEST_DIRNAME/../bin" && pwd)/awake" "$BATS_TEST_TMPDIR/Caffeine"
  run "$BATS_TEST_TMPDIR/Caffeine" 1
  [ "$status" -eq 0 ]
  [[ "$output" == *"You can close the lid"* ]] || return 1
  run "$BATS_TEST_TMPDIR/Caffeine" off
  [ "$status" -eq 0 ]
  [ "$(cat "$PMSET_STATE_FILE")" = 0 ]
  no_guard_left
}

@test "Control-C while awake is starting leaves nothing on" {
  export FAKE_GUARD=slow KEEP_CAFFEINATE=1
  stub_mic absent
  for signal in INT TERM; do
    rm -f "$GUARD_PIDS"
    # Control-C goes to every program in the window, so give awake its own group.
    # bash makes background jobs ignore INT, and perl puts that back to normal.
    perl -e 'setpgrp; $SIG{INT} = "DEFAULT"; exec @ARGV' "$AWAKE" 1 >"$BATS_TEST_TMPDIR/out" 2>&1 3>&- &
    starting=$!
    for _ in {1..100}; do
      [[ -f "$GUARD_PIDS" ]] && break
      sleep 0.05
    done
    read -r caffeine _ <"$AWAKE_STATE_DIR/pid"
    kill "-$signal" "-$starting"
    wait "$starting" || true
    grep -q "stopped, so Awake isn't on" "$BATS_TEST_TMPDIR/out"
    if kill -0 "$caffeine" 2>/dev/null; then return 1; fi
    sleep 1.2 # long enough for a guard that was starting to turn sleep off
    no_guard_left
    [ "$(cat "$PMSET_STATE_FILE")" = 0 ]
    [ ! -f "$AWAKE_STATE_DIR/pid" ]
    [ ! -f "$AWAKE_STATE_DIR/lid" ]
  done
}

@test "Control-C still cleans up when the output has nowhere to go" {
  export FAKE_GUARD=slow KEEP_CAFFEINATE=1
  stub_mic absent
  mkfifo "$BATS_TEST_TMPDIR/pipe"
  /bin/sleep 60 <"$BATS_TEST_TMPDIR/pipe" 3>&- &
  reader=$!
  perl -e 'setpgrp; $SIG{INT} = "DEFAULT"; exec @ARGV' "$AWAKE" 1 >"$BATS_TEST_TMPDIR/pipe" 2>&1 3>&- &
  starting=$!
  for _ in {1..100}; do
    [[ -f "$GUARD_PIDS" ]] && break
    sleep 0.05
  done
  kill "$reader"
  wait "$reader" 2>/dev/null || true
  kill -INT "-$starting"
  wait "$starting" || true
  sleep 1.2
  no_guard_left
  [ "$(cat "$PMSET_STATE_FILE")" = 0 ]
  [ ! -f "$AWAKE_STATE_DIR/pid" ]
  [ ! -f "$AWAKE_STATE_DIR/lid" ]
}

@test "Control-C while a new run replaces an earlier one stops both, and says so" {
  export KEEP_CAFFEINATE=1 FAKE_GUARD=real AWAKE_LID_POLL_SECONDS=2 # slow to leave
  stub_mic absent
  run "$AWAKE" 1 unlock
  [ "$status" -eq 0 ]
  read -r caffeine _ <"$AWAKE_STATE_DIR/pid"
  perl -e 'setpgrp; $SIG{INT} = "DEFAULT"; exec @ARGV' "$AWAKE" 1 >"$BATS_TEST_TMPDIR/out" 2>&1 3>&- &
  starting=$!
  for _ in {1..100}; do
    if grep -q 'awake-lid-release' "$SUDO_LOG"; then break; fi
    sleep 0.05
  done
  kill -INT "-$starting"
  wait "$starting" || true
  grep -q "stopped, so Awake isn't on" "$BATS_TEST_TMPDIR/out"
  if kill -0 "$caffeine" 2>/dev/null; then return 1; fi
  no_guard_left
  [ "$(cat "$PMSET_STATE_FILE")" = 0 ]
  [ "$(cat "$SAVER_STATE_FILE")" = 300 ]
}

@test "closing the window while awake is starting lets it finish" {
  export FAKE_GUARD=slow KEEP_CAFFEINATE=1
  stub_mic absent
  perl -e 'setpgrp; exec @ARGV' "$AWAKE" 1 unlock >"$BATS_TEST_TMPDIR/out" 2>&1 3>&- &
  starting=$!
  for _ in {1..100}; do
    [[ -f "$GUARD_PIDS" ]] && break
    sleep 0.05
  done
  kill -HUP "-$starting"
  wait "$starting"
  [ "$(cat "$PMSET_STATE_FILE")" = 1 ]
  run "$AWAKE" status
  [[ "$output" == *"You can close the lid"* ]] || return 1
  [[ "$output" == *"won't lock itself"* ]] || return 1
  run "$AWAKE" off
  [ "$status" -eq 0 ]
  [ "$(cat "$PMSET_STATE_FILE")" = 0 ]
  no_guard_left
}

@test "a start finishes even if its warning has nowhere to go" {
  export FAKE_GUARD=fails KEEP_CAFFEINATE=1
  stub_mic absent
  mkfifo "$BATS_TEST_TMPDIR/pipe"
  /bin/sleep 60 <"$BATS_TEST_TMPDIR/pipe" 3>&- &
  reader=$!
  "$AWAKE" 1 unlock >"$BATS_TEST_TMPDIR/pipe" 2>&1 3>&- &
  starting=$!
  for _ in {1..100}; do
    [[ -f "$AWAKE_STATE_DIR/pid" ]] && break
    sleep 0.05
  done
  kill "$reader"
  wait "$reader" 2>/dev/null || true
  wait "$starting" || true
  run "$AWAKE" status
  [[ "$output" == *"Keep the lid open"* ]] || return 1
  [[ "$output" == *"won't lock itself"* ]] || return 1
  run "$AWAKE" off
  [ "$status" -eq 0 ]
  [ "$(cat "$SAVER_STATE_FILE")" = 300 ]
}

@test "Control-C never says Awake is off when the Mac won't say whether sleep is" {
  export FAKE_HELPER_READY=1 FAKE_HELPER_START_SECONDS=0.6 FAKE_PMSET_SILENT=1 KEEP_CAFFEINATE=1
  stub_mic absent
  perl -e 'setpgrp; $SIG{INT} = "DEFAULT"; exec @ARGV' "$AWAKE" 1 >"$BATS_TEST_TMPDIR/out" 2>&1 3>&- &
  starting=$!
  for _ in {1..100}; do
    [[ -f "$PMSET_STATE_FILE.started" ]] && break
    sleep 0.05
  done
  kill -INT "-$starting"
  wait "$starting" || true
  if grep -q "isn't on" "$BATS_TEST_TMPDIR/out"; then return 1; fi
  grep -q "couldn't check whether normal sleep is back on" "$BATS_TEST_TMPDIR/out"
  [ "$(cat "$PMSET_STATE_FILE")" = 0 ] # it still stopped the helper
  # open can't settle this without a password, so it sends you to awake off.
  : >"$SUDO_LOG"
  run "$AWAKE" 1 open
  [ "$status" -ne 0 ]
  [[ "$output" == *"Type awake off"* ]] || return 1
  [ ! -s "$SUDO_LOG" ]
}

@test "no answer about the sleep setting never counts as normal sleep" {
  export KEEP_CAFFEINATE=1
  run "$AWAKE" 1
  [ "$status" -eq 0 ]
  export FAKE_PMSET_SILENT=1
  run "$AWAKE" status
  [[ "$output" == *"Keep the lid open"* ]] || return 1
  [[ "$output" == *"couldn't check the sleep setting"* ]] || return 1
  [[ "$output" != *"Something turned normal sleep back on"* ]] || return 1
  run "$AWAKE" off
  [ "$status" -ne 0 ]
  [[ "$output" == *"couldn't check whether normal sleep is back on"* ]] || return 1
  [[ "$output" != *"can sleep normally now"* ]] || return 1
  [ "$(cat "$PMSET_STATE_FILE")" = 0 ] # it still tried
  [ -f "$AWAKE_STATE_DIR/lid" ]
  unset FAKE_PMSET_SILENT
  run "$AWAKE" off
  [ "$status" -eq 0 ]
  [ ! -f "$AWAKE_STATE_DIR/lid" ]
}

@test "helper-status says in plain words whether the setup is done" {
  run "$AWAKE" helper-status
  [ "$status" -ne 0 ]
  [[ "$output" == *"the setup isn't done"* ]] || return 1
  export FAKE_HELPER_READY=1
  run "$AWAKE" helper-status
  [ "$status" -eq 0 ]
  [[ "$output" == "awake-lid-helper 1.0.1"* ]] || return 1
  [[ "$output" == *"The setup is done"* ]] || return 1
}
