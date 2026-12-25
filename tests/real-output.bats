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
  done
  # Setup asks through that one function, every time.
  [ "$(grep -c '/SleepDisabled/' "$REPO/scripts/setup-lid-helper.sh")" -eq 1 ]
}

@test "pressing Return at the question asks for a number instead of printing a raw error" {
  run env PATH="$STUBS:$PATH" "$REPO/bin/awake" <<<""
  [ "$status" -ne 0 ]
  [[ "$output" == *"please give a positive number of hours"* ]]
  [[ "$output" != *"unbound variable"* ]]
}
