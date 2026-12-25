# Passwords and safety

This page lists what Awake changes on your Mac, when your Mac asks for your password, and how to undo all of it.  For everything else, go back to [the main page](../README.md).

- [When you'll be asked for your password](#when-youll-be-asked-for-your-password)
- [What each word changes](#what-each-word-changes)
- [What runs as the administrator](#what-runs-as-the-administrator)
- [The one-time setup](#the-one-time-setup)
- [If something goes wrong](#if-something-goes-wrong)
- [What unlock can and can't do](#what-unlock-can-and-cant-do)
- [Using a Mac with the lid closed](#using-a-mac-with-the-lid-closed)
- [The microphone and camera](#the-microphone-and-camera)
- [Updating](#updating)
- [Remove everything](#remove-everything)

## When you'll be asked for your password

Your Mac asks the question, and Awake never sees what you type.

| What you do | Before the one-time setup | After the setup |
| --- | --- | --- |
| `awake 1` or `awake 1 unlock` | No | No |
| `awake 1 lid` or `awake 1 unlock lid` | Yes, when it starts | No |
| `awake off` after a `lid` session | Yes, if sleep is still turned off | No |
| A new `lid` session while one is running | Yes, and it can ask twice | No |
| `awake status` or `awake helper-status` | No | No |
| `awake setup` | Yes, once | No |
| `awake uninstall-helper` | Not needed | Yes |
| Installing with the one line | Usually | Usually |

When the time runs out by itself, nothing asks for your password.

If you don't enter your password when `lid` asks for it, Awake keeps your Mac awake with the lid open.  Closing the lid puts it to sleep, as usual.

## What each word changes

**`awake 1`** runs `caffeinate`, a command that comes with every Mac.  It keeps the Mac and its screen on, and it stops when the time is up.  No settings change.  Your Mac may still lock itself, so add `unlock` if you don't want that.

**`unlock`** sets the time before your screen saver starts to zero, which means never.  When the session ends, Awake puts back the number you had before.  If you choose a different number while Awake is running, it keeps yours.  (If you choose Never, Awake can't tell that from its own setting, so it puts the old number back.)  Your password settings stay the same.

**`lid`** turns off sleep for the whole Mac with `pmset -a disablesleep 1`, on battery and when it's plugged in.  When the session ends, it runs `pmset -a disablesleep 0`, and closing the lid puts your Mac to sleep again.

Starting `awake 1` while a `lid` session is running gives you a message to type `awake off` first.  It won't surprise you with a password prompt.

If you type `awake off` when no session is running, it also stops any `caffeinate` you started yourself with the same options Awake uses.

## What runs as the administrator

Your Mac calls the administrator "root."  `awake 1` and `unlock` never use it.  These do:

- **A `lid` session, before the setup.**  A small guard runs until the session ends.  It turns sleep off and on again, checks once a second whether the lid is open, looks for the built-in microphone, and restarts the Mac's sound (`killall coreaudiod`) if the microphone doesn't come back after you open the lid.  That can happen once each time you open it.
- **`awake off` after that session.**  It stops the guard and turns sleep back on.
- **A `lid` session, after the setup.**  The helper below does the same work.
- **`awake setup` and `awake uninstall-helper`.**  They add and remove the helper.
- **The one-line installer.**  It copies three files into `/usr/local`.

## The one-time setup

`awake setup` adds a small helper and gives your account permission to run three things without a password: start a `lid` session of up to 24 hours, stop your own session, and ask for its status.  The permission doesn't cover any other command, and you still need your password to change sleep settings yourself.

The setup also adds a recovery job.  It checks about every five seconds, all the time, for a session that ended badly, and it turns normal sleep back on if it finds one.  It keeps checking until you run `awake uninstall-helper`.

Before the setup says it's finished, it runs two short tests.  It lets one session run out, stops another partway through, and checks that normal sleep comes back both times.

It adds these files:

- `/Library/PrivilegedHelperTools/com.dancumberland.awake-lid` (the helper)
- `/private/etc/sudoers.d/awake-lid` (the permission for your account)
- `/Library/LaunchDaemons/com.dancumberland.awake-lid-watchdog.plist` (the recovery job)
- `/var/db/com.dancumberland.awake-lid/` (its notes and logs, which only the administrator can open)

The helper ignores your shell's startup files, and it runs only programs that come with macOS, by their full paths.

Updating Awake doesn't change a helper that's already there.  To replace it, run `awake uninstall-helper`, and then `awake setup`.

## If something goes wrong

- **You close the Terminal window.**  Awake keeps going until the time is up.
- **You restart your Mac during `awake 1`.**  The session is over, and there's nothing to put back.
- **You restart during `unlock`.**  The session is over, and your screen saver setting comes back after you log in.
- **You restart during `lid`.**  The session is over.  If you've done the setup, normal sleep comes back when your Mac starts.  If you haven't, it may still be off, so type `awake off`.
- **Awake crashes during `unlock`.**  A temporary job checks about every five seconds and puts your setting back.  It removes itself afterward, and `unlock` won't start without it.
- **Awake crashes during `lid`, and you've done the setup.**  The recovery job turns normal sleep back on.
- **Awake crashes during `lid`, and you haven't done the setup.**  Sleep can stay off, even after the time is up, until you type `awake off`.
- **You aren't sure.**  Type `awake status`.  If sleep is off and no session is running, it tells you.

`awake off` turns normal sleep back on.  There's one exception: once you've done the setup, `awake off` can only undo a sleep setting that Awake's own helper made.  If something else turned sleep off, `awake off` stops and says so.  This line turns it back on, and it asks for your password:

```sh
sudo pmset -a disablesleep 0
```

If Awake can't put a setting back, it keeps its notes and tells you, so you can type `awake off` again.  Keep Awake installed until that works.

The logs from `unlock` are in `~/.cache/awake/`.

## What unlock can and can't do

`unlock` keeps your Mac from locking because nobody has touched it.  Start with your Mac unlocked.

You can still lock it yourself.  Awake won't type your password, undo a lock, or get around rules your company has set.  While it's on, anybody who walks up to your Mac can use it.

## Using a Mac with the lid closed

If you have an outside monitor, a keyboard, a mouse, and power plugged in, macOS already lets you work with the lid closed, and you don't need `lid`.

For a laptop by itself, use `awake 1 lid`.  Add `unlock` if an AI assistant or another program needs to use the screen while the lid is closed.  That has been tested once, for about a minute, on one laptop, where a program could still control the apps and take screenshots.  Try it on your own Mac before you count on it, because Macs, apps, and company rules differ.  If closing the lid locks your Mac, Awake doesn't undo that.

A closed Mac that's awake runs at full power with the screen off, so plug it in for anything long.  Awake doesn't check your battery.

## The microphone and camera

Your Mac turns off its built-in microphone when you close the lid.  [On newer laptops, Apple builds that into the hardware.](https://support.apple.com/guide/security/hardware-microphone-disconnect-secbbd20b00b/web)  The camera is covered, so it can't see anything.  A microphone you plug in can keep working.

Opening the lid usually brings the built-in microphone back.  Once in a while, it stays missing.

A `lid` session handles that for you.  When it starts, Awake notes whether your Mac has a built-in microphone.  When you open the lid, it waits about four seconds, and if the microphone hasn't come back, it restarts your Mac's sound.  Other sound can cut out for a second or two.

If the session has already ended and the microphone is missing, `awake status` and `awake off` usually tell you, and give you this line to type:

```sh
sudo killall coreaudiod
```

Run it between calls, because it cuts the sound for a moment.

Awake doesn't do anything to the camera.

## Updating

If you use Homebrew:

```sh
brew update
brew upgrade awake
awake --version
```

If you installed it with the one line, run that line again.

In version 3, `awake 1` also kept your Mac awake with the lid closed.  Now you add the word `lid` for that.

## Remove everything

Stop Awake first.  If you ran the setup, undo it next with the second line, while Awake is still there to do it.  That turns normal sleep back on, and removes the helper, the permission, and the recovery job.  Removing Awake without this step leaves them in place.

```sh
awake off
awake uninstall-helper
```

If you installed it with Homebrew:

```sh
brew uninstall awake
```

If you installed it with the one line:

```sh
sudo rm -f /usr/local/bin/awake
sudo rm -f /usr/local/libexec/awake/awake-lid-helper /usr/local/libexec/awake/setup-lid-helper.sh
sudo rmdir /usr/local/libexec/awake
```

If you chose another place with `AWAKE_INSTALL_PREFIX`, use it in place of `/usr/local`.

Two folders of notes and logs stay behind, and you can delete them once everything above has worked: `~/.cache/awake` and, if you ran the setup, `/var/db/com.dancumberland.awake-lid`.

<p><a href="https://dancumberland.com"><picture>
  <source media="(max-width: 600px)" srcset="../assets/footer-phone.svg">
  <img src="../assets/footer.svg" width="840" alt="Made by Dan Cumberland.  See more at dancumberland.com.">
</picture></a></p>
