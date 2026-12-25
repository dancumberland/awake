# Passwords and safety

This page lists what Awake changes on your Mac, when it asks for your password, and how to undo all of it.

- [When it asks for your password](#when-it-asks-for-your-password)
- [What each mode changes](#what-each-mode-changes)
- [The one-time setup](#the-one-time-setup)
- [If something goes wrong](#if-something-goes-wrong)
- [What unlock does and doesn't do](#what-unlock-does-and-doesnt-do)
- [Using a Mac with the lid closed](#using-a-mac-with-the-lid-closed)
- [The microphone and camera](#the-microphone-and-camera)
- [Updating from an older version](#updating-from-an-older-version)
- [Remove everything](#remove-everything)

## When it asks for your password

| What you type | Does it ask? |
| --- | --- |
| `awake 1` | No |
| `awake 1 unlock` | No |
| `awake 1 lid` or `awake 1 unlock lid` | Yes, each time, unless you've done the one-time setup |
| `awake setup` | Yes, once |
| `awake uninstall-helper` | Yes, once |
| `awake status` | No |
| `awake off` | Only if it has to turn normal sleep back on after a `lid` session and you haven't done the setup |

If you don't enter your password when `lid` asks for it, Awake still keeps your Mac awake with the lid open.  Closing the lid puts it to sleep, as usual.

## What each mode changes

**`awake 1`** runs `caffeinate`, a command that comes with every Mac, and stops it when the time is up.  It doesn't change any settings.

**`unlock`** sets the time before your screen saver starts to zero, which means never.  When the session ends, Awake puts back the number you had before.  If you change that setting yourself while Awake is running, Awake leaves your new choice alone.  Your password settings stay as they are.

**`lid`** changes a sleep setting for the whole Mac, and macOS only lets an administrator do that.  Awake runs these commands as the administrator (root):

- `pmset -a disablesleep 1` when the session starts, so closing the lid doesn't put the Mac to sleep.
- `pmset -a disablesleep 0` when the session ends, so it does again.
- `killall coreaudiod`, once, if the built-in microphone doesn't come back after you open the lid.  macOS starts its sound system again right away.

## The one-time setup

`awake setup` installs a small helper that can do three things: start a `lid` session of up to 24 hours, stop your own session, and report its status.  It gives your account permission to run those three things without a password.  It can't run any other command, and it doesn't let you or anybody else use `pmset` without a password.

Before it says it's finished, the setup starts two short test sessions.  It lets one run out, stops the other one partway through, and checks that your Mac's normal sleep comes back both times.

To see whether the helper is installed, type `awake helper-status`.

These are the files it adds:

- `/Library/PrivilegedHelperTools/com.dancumberland.awake-lid` (the helper)
- `/private/etc/sudoers.d/awake-lid` (the permission for your account)
- `/Library/LaunchDaemons/com.dancumberland.awake-lid-watchdog.plist` (a job that checks for a session that ended badly)
- `/var/db/com.dancumberland.awake-lid/` (its notes and log, which only the administrator can read)

The helper ignores your shell's startup files and only runs programs that come with macOS, by their full paths.  Installing a newer version of Awake doesn't replace the helper.  To replace it, run `awake uninstall-helper`, and then `awake setup`.

## If something goes wrong

- **You close the Terminal window.**  Awake keeps running until the time is up.
- **You restart your Mac.**  The session ends.  If you'd used `unlock`, Awake puts your screen saver setting back when you log in.  If you'd used `lid` with the one-time setup, the helper's job turns normal sleep back on.  If you'd used `lid` without the setup, type `awake off` once.
- **Awake crashes during an `unlock` session.**  A small temporary job checks every five seconds and puts your screen saver setting back.  It removes itself when it's done.  `unlock` won't start unless that job is in place.
- **Awake crashes during a `lid` session, and you've done the setup.**  The helper's job also checks every five seconds, and it turns normal sleep back on.
- **You're not sure.**  Type `awake status`.  If your Mac's sleep is still turned off and no session is running, it says so, and `awake off` fixes it.

If Awake can't put a setting back, it keeps its notes and tells you, so you can type `awake off` again.  Don't remove Awake until that works.

If an older `lid` session left sleep turned off, `awake 1` stops and tells you to type `awake off` first.  It won't surprise you with a password prompt.

The record of what the `unlock` job did is in `~/.cache/awake/unlock-recovery.log`.

## What unlock does and doesn't do

`unlock` keeps your Mac from locking because nobody has touched it.  You can still lock it yourself, and it won't type your password, undo a lock, or get around rules your company has set on the Mac.  Unlock your Mac before you start.

While it's on, anybody who sits down at your Mac can use it.

## Using a Mac with the lid closed

If you have an outside monitor, a keyboard, a mouse, and power plugged in, macOS already lets you work with the lid closed.  You don't need `lid` for that.

For a laptop by itself, use `awake 1 lid`.  Add `unlock` if an AI assistant or another program needs to use the screen while the lid is closed.  We tested that once, for a short time, on one laptop: a program could control the apps and take screenshots.  Macs, apps, and company rules differ, so try it on yours before you count on it.  Awake doesn't get around a lock that closing the lid sets off, and it doesn't create a pretend screen.

A closed Mac that's awake runs at full power with its screen off, so it uses the battery much faster than a sleeping one.  Plug it in for anything long.

## The microphone and camera

macOS turns off the built-in microphone and camera while the lid is closed, and they disappear from apps like Zoom.  That happens on every Mac laptop, with or without Awake.  A microphone you plug in can keep working.

Opening the lid usually brings both back.  Sometimes the microphone stays missing.

In a `lid` session, Awake notes whether your Mac has a built-in microphone when it starts.  When you open the lid, it waits about four seconds.  If the microphone hasn't come back, it restarts the Mac's sound system.  That takes a second or two and interrupts any other sound that's playing, so Awake only does it when the lid was closed and the microphone is missing.

If the session has already ended, `awake status` and `awake off` tell you when the microphone is missing and give you the command that brings it back:

```sh
sudo killall coreaudiod
```

Run it between calls, because it cuts the sound for a moment.

## Updating from an older version

```sh
brew update
brew upgrade awake
awake --version
```

If you didn't use Homebrew, run the install line again.

In version 3, plain `awake` kept your Mac awake with the lid closed.  Now you have to add the word `lid`.

## Remove everything

Stop Awake first.  If you did the one-time setup, remove the helper next, while Awake is still there to do it.  It asks for your password once, turns normal sleep back on, and takes away the permission, the job, and the helper.

```sh
awake off
awake uninstall-helper    # only if you ran awake setup
```

If you installed it with Homebrew:

```sh
brew uninstall awake
```

If you used the install line:

```sh
sudo rm -f /usr/local/bin/awake
sudo rm -f /usr/local/libexec/awake/awake-lid-helper /usr/local/libexec/awake/setup-lid-helper.sh
sudo rmdir /usr/local/libexec/awake
```

If you chose another folder with `AWAKE_INSTALL_PREFIX`, use that folder in place of `/usr/local`.

Removing the helper keeps its log in `/var/db/com.dancumberland.awake-lid/`, in case you need to see what happened.
