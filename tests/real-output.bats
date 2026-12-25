#!/usr/bin/env bats
# Both faults hid behind stand-ins that print one short line.  These print what a real Mac prints.
setup() {
  REPO="$BATS_TEST_DIRNAME/.."
  STUBS="$BATS_TEST_TMPDIR/stubs"
  mkdir -p "$STUBS" "$BATS_TEST_TMPDIR/state"
  export AWAKE_STATE_DIR="$BATS_TEST_TMPDIR/state" LOG="$BATS_TEST_TMPDIR/log" TURN="$BATS_TEST_TMPDIR/turn"
  echo 0 >"$TURN"
  cat >"$STUBS/ioreg" <<'EOF'
#!/bin/bash
# A real ioreg prints about 20 KB, with the lid near the top.
n=$(cat "$TURN"); echo $((n + 1)) >"$TURN"
state=No; ((n == 0)) && state=Yes
echo "    |   \"AppleClamshellState\" = ${LID:-$state}"
for ((i = 0; i < 4000; i++)); do echo "    |   \"SomeOtherProperty$i\" = Yes, and a long value after it" || exit 1; done
EOF
  printf '#!/bin/bash\necho "{}"\n' >"$STUBS/system_profiler"
  printf '#!/bin/bash\necho "killall $*" >>"$LOG"\n' >"$STUBS/killall"
  printf '#!/bin/bash\necho "pmset $*" >>"$LOG"\n' >"$STUBS/pmset"
  cat >"$STUBS/date" <<'EOF'
#!/bin/bash
[[ "$1" == "+%s" ]] || exec /bin/date "$@"
n=$(cat "$TURN.date" 2>/dev/null || echo 99); echo $((n + 1)) | tee "$TURN.date"
EOF
  chmod +x "$STUBS"/*
}

@test "the lid guard sees the lid in a full-length ioreg listing, and restarts the sound" {
  run env PATH="$STUBS:$PATH" AWAKE_LID_POLL_SECONDS=0 AWAKE_MIC_GRACE_SECONDS=0 "$REPO/bin/awake" awake-lid-guard 4 1
  [ "$status" -eq 0 ]
  grep -q 'killall coreaudiod' "$LOG"
}

@test "the helper reads the lid from a full-length ioreg listing" {
  sed "s#/usr/sbin/ioreg#$STUBS/ioreg#" "$REPO/libexec/awake-lid-helper" >"$BATS_TEST_TMPDIR/helper"
  for i in 1 2 3 4 5; do
    run env LID=Yes HELPER="$BATS_TEST_TMPDIR/helper" /bin/bash -p -c 'source "$HELPER"; lid_closed'
    [ "$status" -eq 0 ]
    run env LID=No HELPER="$BATS_TEST_TMPDIR/helper" /bin/bash -p -c 'source "$HELPER"; lid_closed'
    [ "$status" -eq 1 ]
  done
}

@test "a Mac that has never turned sleep off counts as sleeping normally" {
  for f in libexec/awake-lid-helper scripts/setup-lid-helper.sh; do
    body=$(grep '^sleep_disabled() ' "$REPO/$f" | sed "s#/usr/bin/pmset#$STUBS/pmset#")
    [ -n "$body" ]
    printf '#!/bin/bash\necho "System-wide power settings:"\necho "Currently in use:"\necho " standby 1"\n' >"$STUBS/pmset"
    [ "$(bash -c "$body; sleep_disabled")" = 0 ]
    printf '#!/bin/bash\necho "System-wide power settings:"\nprintf " SleepDisabled\\t\\t1\\n"\n' >"$STUBS/pmset"
    [ "$(bash -c "$body; sleep_disabled")" = 1 ]
    # An app's name on the "sleep prevented by" line isn't the setting.
    printf '#!/bin/bash\nprintf " SleepDisabled\\t\\t1\\n sleep 0 (sleep prevented by SleepDisabledHelper)\\n"\n' >"$STUBS/pmset"
    [ "$(bash -c "$body; sleep_disabled")" = 1 ]
    # No answer, or a failure, must never count as normal sleep.
    printf '#!/bin/bash\nexit 1\n' >"$STUBS/pmset"
    [ "$(bash -c "$body; sleep_disabled")" = "" ]
  done
  # Setup asks through that one function, every time.
  [ "$(grep -c '== "SleepDisabled"' "$REPO/scripts/setup-lid-helper.sh")" -eq 1 ]
}

@test "pressing Return at the question asks for a number instead of printing a raw error" {
  run env PATH="$STUBS:$PATH" "$REPO/bin/awake" <<<""
  [ "$status" -ne 0 ]
  [[ "$output" == *"please give a positive number of hours"* ]] || return 1
  [[ "$output" != *"unbound variable"* ]] || return 1
  run bash -c 'PATH="$1:$PATH" "$2" <&-' _ "$STUBS" "$REPO/bin/awake"
  [ "$status" -ne 0 ]
  [[ "$output" != *"unbound variable"* ]] || return 1
}

# Runs the uninstall part of setup without root: stand-ins for every privileged command.
uninstall_with() { # $1 = what pmset prints, $2 = a state file to leave behind
  export HOME_DIR="$BATS_TEST_TMPDIR/un$RANDOM"
  mkdir -p "$HOME_DIR/state"
  touch "$HOME_DIR/state/installed" "$HOME_DIR/rule" "$HOME_DIR/plist"
  [ -z "${2:-}" ] || touch "$HOME_DIR/state/$2"
  printf '#!/bin/bash\necho "sleep override is not owned by this helper" >&2\nexit 1\n' >"$HOME_DIR/helper"
  printf '#!/bin/bash\n%s\n' "$1" >"$STUBS/pmset"
  printf '#!/bin/bash\necho 0:700\n' >"$STUBS/stat"
  printf '#!/bin/bash\nexit 0\n' >"$STUBS/ok"
  chmod +x "$STUBS"/* "$HOME_DIR/helper"
  sed -e 's#^\[\[ $EUID -eq 0 \]\].*#:#' -e 's#^secure_parent /.*#:#' \
    -e "s#^HELPER=.*#HELPER=$HOME_DIR/helper#" -e "s#^RULE=.*#RULE=$HOME_DIR/rule#" \
    -e "s#^PLIST=.*#PLIST=$HOME_DIR/plist#" -e "s#^STATE=.*#STATE=$HOME_DIR/state#" \
    -e "s#/usr/bin/pmset#$STUBS/pmset#g" -e "s#/usr/bin/stat#$STUBS/stat#g" \
    -e "s#/bin/launchctl#$STUBS/ok#g" -e "s#/usr/sbin/visudo#$STUBS/ok#g" \
    "$REPO/scripts/setup-lid-helper.sh" >"$HOME_DIR/setup"
  run /bin/bash -p "$HOME_DIR/setup" uninstall
}

@test "uninstall gets past an old helper that can't read a Mac without the sleep setting" {
  uninstall_with 'echo " standby 1"'
  [ "$status" -eq 0 ]
  [ ! -e "$HOME_DIR/helper" ]
}

@test "uninstall keeps the helper when sleep is off, unknown, or a session is running" {
  uninstall_with 'echo " SleepDisabled 1"'
  [ "$status" -ne 0 ]
  [ -e "$HOME_DIR/helper" ]
  uninstall_with 'exit 1'
  [ "$status" -ne 0 ]
  [ -e "$HOME_DIR/helper" ]
  for left in token lock; do # running, and just starting
    uninstall_with 'echo " SleepDisabled 0"' "$left"
    [ "$status" -ne 0 ]
    [ -e "$HOME_DIR/helper" ]
  done
}

@test "the command and the helper agree on the helper's version" {
  v=$(sed -n 's/^LID_HELPER_VERSION="\([^"]*\)".*/\1/p' "$REPO/bin/awake")
  [ -n "$v" ]
  grep -q "echo \"awake-lid-helper $v\"" "$REPO/libexec/awake-lid-helper"
}

# This one asks the Mac it runs on, with no stand-ins, and changes nothing.
@test "a MacBook has a lid, and other Macs don't" {
  model=$(system_profiler SPHardwareDataType | sed -n 's/^ *Model Name: //p')
  [ -n "$model" ]
  want=1
  [[ "$model" == MacBook* ]] && want=0
  body=$(sed -n '/^has_lid() {/,/^}/p' "$REPO/bin/awake")
  [ -n "$body" ]
  run bash -c "set -o pipefail; $body; has_lid"
  echo "model: $model, has_lid: $status"
  [ "$status" -eq "$want" ]
}
