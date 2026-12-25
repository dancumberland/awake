# Changelog

All notable changes to this project are documented here. Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [5.0.0] - 2026-12-25

### Changed
- **`awake 1` keeps your Mac awake with the lid open or closed.**  In version 4, you had to add the word `lid`.  You can still type it, and it does the same thing as leaving it out.
- Your Mac asks for your password when you type `awake 1` on a laptop, because Awake changes a sleep setting for the whole computer.  Type `awake setup` once, and Awake won't ask each time.
- If you don't type your password, Awake starts anyway, and your Mac goes to sleep if you close the lid.
- A Mac without a lid never needs the password or the setup.
- The messages are in plainer language.  When you can close the lid, they remind you to plug in your Mac, and to keep it out of a bag, because it can get hot.
- `awake setup` tells you when the helper on your Mac is from an older version.

### Added
- `awake 1 open` works the way `awake 1` did in version 4.  It doesn't need your password, and your Mac goes to sleep when you close the lid.

### Fixed
- Awake checks that sleep is off before it says you can close the lid.  If you hadn't run the setup, it used to say so without checking.
- If you start Awake again while it's on, and you haven't run the setup, your Mac stays awake when you close the lid.  Before this version, the earlier run could turn sleep back on a moment later.
- If Awake is still on when you open the lid, and the built-in microphone doesn't come back, Awake restarts your Mac's sound to bring it back.  It was supposed to do this already, but its lid check almost always mistook a closed lid for an open one, so the repair hardly ever ran.
- `awake setup` works on a Mac that has never turned sleep off.  It used to stop with `sleep is already disabled`, because macOS doesn't list that sleep setting on those Macs, and the setup took that to mean sleep was off.
- `awake setup` makes the folder `/Library/PrivilegedHelperTools` if your Mac doesn't have it yet.  It used to stop with `unsafe or missing directory`.
- If you press Return without typing anything when `awake` asks how long, it tells you to give a number of hours, and then it stops.  It used to print an error that didn't explain what was wrong.

### If you're coming from version 4
- If you're used to typing `awake 1` and closing your Mac to put it to sleep, type `awake 1 open` from now on, or type `awake off` before you close it.  A closed Mac that's awake keeps running, and it can get hot in a bag.
- If you've run `awake setup`, Awake can keep a closed Mac awake for up to 24 hours at a time.  For longer, add `open`, as in `awake 48 open`, and leave the lid open.
- If you've run `awake setup`, updating doesn't replace the helper, so you won't get the microphone repair until you replace it yourself.  Type `awake off`, then `awake uninstall-helper`, and then `awake setup`.  After that, `awake helper-status` says `awake-lid-helper 1.0.1`.

## [4.1.0] - 2026-10-31

### Added
- Homebrew and standalone distributions include the optional helper and setup files; setup discovery supports source and packaged layouts.
- Optional `awake setup` installs a root-owned fixed-function lid helper and an account-specific NOPASSWD rule for bounded start, stop, and status operations.
- Helper-backed lid sessions require no recurring admin prompt and are limited to 24 hours. `awake uninstall-helper` removes the grant and installed helper/job after restoring sleep.
- Root-only lease state, process/token/boot binding, timed restoration, and a separately scheduled recovery watchdog. Installer commissions real expiry and killed-worker recovery.

## [4.0.0] - 2026-10-30

### Changed
- Default `awake` and `awake [hours] unlock` are password-free and leave lid sleep under macOS control.
- Lid-close sleep suppression now requires the explicit `lid` option, e.g. `awake 1 lid` or `awake 1 unlock lid`; only this mode asks for admin access.
- Ordinary sessions fail without prompting if an existing privileged sleep override requires cleanup. `awake off` retains that recovery path.
- Help and interactive hints distinguish password-free idle protection from privileged laptop-only lid suppression. One short laptop-only physical test verified an unlocked session, native GUI actions, screenshots, and automatic restoration with `awake .02 unlock lid`; broader hardware/app and long-duration behavior remains unverified.

## [3.1.0] - 2026-10-30

### Added
- Optional `awake 1 unlock`, `awake unlock 1`, and `awake unlock` mode to pause the idle screen saver for the session without changing password requirements.
- Interactive duration examples and support for entering `1 unlock` at the prompt.
- Exact timeout restoration on expiry, off, replacement, or caffeinate exit; independent temporary launchd recovery after a killed guard or reboot, with synchronous recovery on the next invocation as well. User timeout changes are preserved.
- Idle-lock mode status and visible startup/recovery failures.

## [3.0.0] - 2026-08-03

### Changed
- Restored the singular workflow: `awake [hours]` once again includes lid-closed operation by default. The separate `mic` and `lid` modes are removed.
- Awake now watches for the lid to reopen and automatically restarts the Mac audio service only when the built-in microphone fails to return after a grace period.
- The built-in microphone remains physically unavailable while the lid is shut; use an external microphone for audio input in that state.

## [2.0.0] - 2026-07-30

### Changed
- `awake [hours]` now defaults to lid-open operation so the built-in microphone and camera remain available. The display may sleep and no administrator password is required.
- Lid-closed operation is now explicit: use `awake lid [hours]`. The built-in microphone and camera remain unavailable while the lid is physically closed, so that mode requires external devices.
- `awake mic [hours]` remains as a compatible alias for the new default.

## [1.1.0] - 2026-07-30

### Added
- `awake mic [hours]` — keep the Mac running with its built-in microphone available while the lid stays open. The display may sleep and no administrator password is required.

## [1.0.0]

Initial public release.

### Added
- `awake [hours]` — keep the Mac awake for a set number of hours, idle-sleep and lid-close both included.
- `awake off` — restore normal sleep. Self-heals a stuck `disablesleep` state even if the tracked session was lost (e.g. after a reboot).
- `awake status` — show remaining awake time, and warn if the system's sleep setting is disabled with no active session.
- Built-in microphone recovery: macOS turns the built-in microphone and camera off while the lid is closed and occasionally fails to re-register the microphone on wake. `awake off` and `awake status` notice and print the `sudo killall coreaudiod` command that restores it. Stays quiet on Macs with no built-in microphone, while the lid is still closed, and when the microphone came back on its own.
- `awake --version`, `awake --help`.
- Runs as a detached background process, so a session survives closing the terminal.
- CI: shellcheck, shfmt, and bats tests on macOS.
