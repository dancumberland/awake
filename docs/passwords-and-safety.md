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

Your Mac asks for your password, and Awake never sees it.  Nothing shows on the screen as you type.  Your account has to be an administrator on this Mac.  If you typed your password in the same Terminal window in the last five minutes, your Mac may not ask again.

| What you do | Before the one-time setup | After the setup |
| --- | --- | --- |
| `awake 1` or `awake 1 unlock` | No | No |
| `awake 1 lid` or `awake 1 unlock lid` | Yes, when it starts | No |
| `awake off` during or after a `lid` session | Yes, if sleep is still turned off | No |
| A new `lid` session while one is running | Yes, and it can ask twice | No |
| `awake status` or `awake helper-status` | No | No |
| `awake setup` | Yes, once | No |
| `awake uninstall-helper` | Not needed | Yes |
| Installing without Homebrew | Usually | Usually |

When the time runs out by itself, nothing asks for your password.

If you don't enter your password when `lid` asks for it, Awake keeps your Mac awake with the lid open.  Closing the lid puts it to sleep, as usual.

## What each word changes

**`awake 1`** runs `caffeinate`, a command that comes with every Mac.  It keeps the Mac and its screen on, and it stops when the time is up.  No settings change.  Your Mac may still lock itself, so add `unlock` if you don't want that.

**`unlock`** sets the time before your screen saver starts to zero, which means never.  When the session ends, Awake puts back the number you had before.  If you choose a different number while Awake is running, it keeps yours.  (If you choose Never, Awake can't tell that from its own setting, so it puts the old number back.)  Your password settings stay the same.

**`lid`** turns off sleep for the whole Mac with `pmset -a disablesleep 1`, on battery and when it's plugged in.  When the session ends, it runs `pmset -a disablesleep 0`, and closing the lid puts your Mac to sleep again.

If you type `awake 1` while a `lid` session is running, Awake tells you to type `awake off` first, and the `lid` session keeps going.

If you've started `caffeinate` yourself with the same options Awake uses, typing `awake off` or starting a new session can stop that, too.

## What runs as the administrator

`awake 1` and `unlock` run with your everyday permissions.  These run as the administrator, the account with full control of your Mac:

- **A `lid` session, before the setup.**  A small program runs until the session ends.  It turns sleep off, turns it back on, watches the lid, and can restart your Mac's sound.
- **`awake off`, to end that session early.**  It stops the program and turns sleep back on.
- **A `lid` session, after the setup.**  The helper below does the same work.
- **`awake setup` and `awake uninstall-helper`.**  They add and remove the helper.
- **The recovery job, after the setup.**  It checks about every five seconds for a session that was cut off by a crash or a restart.
- **The installer, if you don't use Homebrew.**  It copies three files into `/usr/local`.

## The one-time setup

If `lid` is on, type `awake off` before you run the setup.

`awake setup` adds a small helper and gives your account permission to do three things without a password: start a `lid` session of up to 24 hours, stop your own session, and ask for its status.  The permission doesn't cover any other command, and you still need your password to change sleep settings yourself.

The setup also adds a recovery job.  It checks about every five seconds, all the time, for a session that ended badly, and it turns normal sleep back on if it finds one.  It keeps checking until you run `awake uninstall-helper`.

Before the setup says it's finished, it runs two short sessions and checks that normal sleep comes back after each one.

It adds these files:

- `/Library/PrivilegedHelperTools/com.dancumberland.awake-lid` (the helper)
- `/private/etc/sudoers.d/awake-lid` (the permission for your account)
- `/Library/LaunchDaemons/com.dancumberland.awake-lid-watchdog.plist` (the recovery job)
- `/var/db/com.dancumberland.awake-lid/` (its records and logs, which need your password to open)

If your Mac doesn't have the `/Library/PrivilegedHelperTools` folder yet, the setup makes it.  Other apps use that folder too, so Awake leaves it there when you undo the setup.

The helper runs only programs that come with macOS, by their full paths, and your own Terminal settings can't change what it runs.

### If the setup stops

If it says `sleep is already disabled` or `unsafe or missing directory`, type `awake --version`.  Versions older than 4.1.1 could stop here by mistake, so if your number is lower, [update Awake](#updating), and then try the setup again.  If you have 4.1.1 or newer and it says `sleep is already disabled`, type `awake off`, and then try the setup again.

If it says `account name cannot be represented safely`, your account's short name, such as `jane.smith`, has a dot or another character the setup can't use.  You can still use `lid` and type your password each time.

If it says `existing file retained`, an earlier setup is still there.  Type `awake uninstall-helper`, and then try the setup again.

If it says `your lid helper is from an older version`, [replace the helper](#updating).

## If something goes wrong

- **You close the Terminal window.**  Awake keeps going until the time is up.
- **You restart your Mac during `awake 1`.**  The session is over, and there's nothing to put back.
- **You restart during `unlock`.**  The session is over, and your screen saver setting comes back after you log in.
- **You restart during `lid`.**  The session is over.  If you've done the setup, normal sleep comes back when your Mac starts.  If you haven't, it may still be off, so type `awake off`.
- **Awake crashes during `unlock`.**  A temporary job checks about every five seconds and puts your setting back.  Then it removes itself.
- **Awake crashes during `lid`, and you've done the setup.**  The recovery job turns normal sleep back on.
- **Awake crashes during `lid`, and you haven't done the setup.**  Sleep can stay off, even after the time is up, until you type `awake off`.
- **You aren't sure.**  Type `awake status`.  If sleep is off and no session is running, it tells you.

If you've done the setup and something other than Awake's helper turned sleep off, `awake off` can't turn it back on, and it tells you so.  This line can, and your Mac asks for your password:

```sh
sudo pmset -a disablesleep 0
```

If Awake can't put a setting back, it tells you and keeps its record of the session, so you can type `awake off` again.  Keep Awake installed until that works.

Awake keeps its records and logs in `~/.cache/awake`.  While `unlock` is on, it also keeps a file in `~/Library/LaunchAgents` with a name that starts with `com.dancumberland.awake.unlock`, and it deletes that file when your setting is back.

## What unlock can and can't do

When nobody touches a Mac for a while, it usually locks itself, and `unlock` prevents that.  Start with your Mac unlocked.

You can still lock it yourself.  Awake won't type your password, undo a lock, or get around rules your company has set.  While it's on, anybody who walks up to your Mac can use it.

## Using a Mac with the lid closed

If you have an external monitor, a keyboard, a mouse, and power plugged in, macOS already lets you work with the lid closed, and you don't need `lid`.

For a laptop by itself, use `awake 1 lid`.  Add `unlock` if an AI assistant or another program needs to use the screen while the lid is closed.  That worked in one test of about a minute on one laptop, where a program could still control the apps and take screenshots, so try it on your own Mac before you count on it.  If closing the lid locks your Mac, Awake doesn't undo that.

A closed Mac that's awake runs at full power with the screen off, so plug it in for anything long, and keep it out of a bag.  Awake doesn't check your battery or how hot your Mac is.

## The microphone and camera

Your Mac turns off its built-in microphone when you close the lid.  [On newer laptops, Apple builds that into the hardware](https://support.apple.com/guide/security/hardware-microphone-disconnect-secbbd20b00b/web), so no program can turn it back on while the lid is closed.  The camera is covered, so it can't see anything.  A microphone you plug in can keep working.

The built-in microphone usually comes back when you open the lid, but once in a while it doesn't.  If a `lid` session is still running, and the microphone was on when you started it, Awake checks about four seconds after you open the lid.  If the microphone is missing, Awake restarts your Mac's sound to bring it back.  The sound cuts out for a moment, so a call or a recording can lose its audio.

If the microphone is still missing, or the session was over before you opened the lid and the microphone didn't come back, type this line:

```sh
sudo killall coreaudiod
```

It restarts your Mac's sound, and your Mac asks for your password.  Run it between calls, because the sound cuts out for a moment.  If `awake status` finds the microphone missing after a `lid` session, it gives you the same line.

## Updating

If you use Homebrew:

```sh
brew update
brew upgrade awake
awake --version
```

If you installed it without Homebrew, go back to [Install it](../README.md#install-it) and run the same line again.

If you finished the setup before you had version 4.1.1, replace the helper, too, because updating Awake doesn't change it.  Until you do, Awake usually can't bring back a missing microphone by itself.  Type `awake off`, then `awake uninstall-helper`, and then `awake setup`.  To check, type `awake helper-status`.  The first line should say `awake-lid-helper 1.0.1`, because the helper has its own version number.

If the setup stopped with a message last time, there's no helper to replace, so type `awake setup`.

In version 3, `awake 1` also kept your Mac awake with the lid closed.  Now you add the word `lid` for that.

## Remove everything

Stop Awake first:

```sh
awake off
```

If you ran the setup, undo it next.  Your Mac asks for your password.  This turns normal sleep back on, and removes the helper, the permission, and the recovery job.  If you remove Awake without this step, they stay on your Mac.

```sh
awake uninstall-helper
```

If you installed it with Homebrew:

```sh
brew uninstall awake
```

If you installed it without Homebrew:

```sh
sudo rm -r /usr/local/bin/awake /usr/local/libexec/awake
```

If you chose another place with `AWAKE_INSTALL_PREFIX`, use it in place of `/usr/local`.

Awake's records and logs stay behind.  Once everything above has worked, this line deletes them:

```sh
rm -r ~/.cache/awake
```

If you ran the setup, this line deletes the helper's records and logs, and your Mac asks for your password:

```sh
sudo rm -r /var/db/com.dancumberland.awake-lid
```

<p><a href="https://dancumberland.com"><picture>
  <source media="(max-width: 600px)" srcset="../assets/footer-phone.svg">
  <img src="../assets/footer.svg" width="840" alt="Made by Dan Cumberland.  See more at dancumberland.com.">
</picture></a></p>
