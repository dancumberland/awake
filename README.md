<!-- HERO -->

Type `awake 1` on your Mac, and it stays awake for an hour, with the screen on.  That gives a big download, a backup, or an AI assistant time to finish while you're away from your desk.  When the hour is up, your Mac goes back to sleeping the way it usually does.

Awake is free, and it only works on a Mac.

**On this page:** [Four ways to use it](#four-ways-to-use-it) · [See it run](#see-it-run) · [Install it](#install-it) · [Close the lid](#close-the-lid) · [Everything you can type](#usage) · [What it changes on your Mac](#what-it-changes-on-your-mac) · [Remove it](#remove-it)

## Four ways to use it

<!-- MODES -->

```sh
awake 1               # stay awake for an hour
awake 1 unlock        # and don't lock because nobody's touched the keyboard
awake 1 lid           # stay awake with the lid closed
awake 1 unlock lid    # both
```

The number is hours.  Use `.5` for 30 minutes, or `2`, `8`, or `24`.  If you type `awake` by itself, it asks you how long.

## See it run

<!-- DEMO -->

You can close the Terminal window, and Awake keeps going until the time is up.  Restarting your Mac ends it.

## Install it

You'll use Terminal, an app that's already on your Mac.  You type a line, press Return, and your Mac does what the line says.

1. Press the Command key and the space bar together, type **Terminal**, and press Return.  A window opens, and it waits for you to type.
2. Copy this line, paste it into the window, and press Return.

   ```sh
   curl -fsSL https://raw.githubusercontent.com/dancumberland/awake/master/install.sh | bash
   ```

3. Your Mac may ask for the password you use to log in, because you're adding a program.  You won't see anything as you type it.  Press Return when you're done.
4. Type `awake 1` and press Return.

**If you already use Homebrew,** use these three lines instead.  Homebrew asks you to trust a new source before it installs from it, and the second line does that.

```sh
brew tap dancumberland/awake
brew trust dancumberland/awake
brew install awake
```

## Close the lid

A Mac laptop goes to sleep when you close it.  Add the word `lid`, and it keeps working.

<!-- LID -->

`lid` changes a sleep setting for the whole computer, so your Mac asks for your password when you start it, and again if you stop it early.  If you'd rather type your password once, run the setup:

```sh
awake setup
```

After that, `lid` won't ask, and each session can run for up to 24 hours.

- **Plug it in.**  A closed Mac that's awake uses its battery much faster than a sleeping one.
- **The built-in microphone is off while the lid is closed.**  Your Mac does that, with or without Awake.  Plug in another microphone if you need to record.
- **Awake checks the microphone when you open the lid.**  Once in a while, a Mac doesn't bring it back.  Awake waits a few seconds, and if the microphone is still missing, it restarts your Mac's sound for you.  It does this while a `lid` session is running.

## Usage

<!-- COMMANDS -->

| Type this | What it does |
| --- | --- |
| `awake 1` | Stays awake for an hour, with the lid open |
| `awake .5` | Stays awake for 30 minutes |
| `awake 24` | Stays awake for a day |
| `awake` | Asks you how long |
| `awake 1 unlock` | Stays awake, and your Mac won't lock because nobody has touched it |
| `awake 1 lid` | Stays awake with the lid open or closed |
| `awake 1 unlock lid` | Does both |
| `awake status` | Tells you how much time is left |
| `awake off` | Stops, and your Mac sleeps the way it usually does |
| `awake setup` | Asks for your password once, so `lid` doesn't have to |
| `awake helper-status` | Tells you whether the setup is done |
| `awake uninstall-helper` | Undoes the setup |
| `awake --version` | Tells you which version you have |
| `awake --help` | Lists everything you can type |

If you start a new session, it takes the place of the one that's running.  A `lid` session has to be stopped with `awake off` before you can start one without `lid`.

## What it changes on your Mac

- **`awake 1`** doesn't change any settings.  It runs `caffeinate`, a command that comes with every Mac.
- **`unlock`** tells your screen saver not to start, and puts your setting back when the time is up.  Your password settings stay the same.  While it's on, anybody who walks up to your Mac can use it.
- **`lid`** turns off sleep for the whole Mac, and turns it back on when the time is up.
- **`awake setup`** adds a small helper that can start and stop a `lid` session without your password.  It can't do anything else.

[Passwords and safety](docs/passwords-and-safety.md) covers every password prompt, everything that runs as an administrator, every file Awake adds, and what happens after a crash or a restart.

## Remove it

```sh
awake off
awake uninstall-helper    # only if you ran awake setup
brew uninstall awake      # only if you installed it with Homebrew
```

If you installed it with the one line, [these are the files to delete](docs/passwords-and-safety.md#remove-everything).

<!-- FOOTER -->
