<p><picture>
  <source media="(prefers-reduced-motion: reduce) and (max-width: 600px)" srcset="assets/hero-phone-still.svg">
  <source media="(prefers-reduced-motion: reduce)" srcset="assets/hero-still.svg">
  <source media="(max-width: 600px)" srcset="assets/hero-phone.svg">
  <img src="assets/hero.svg" width="840" alt="Awake.  A laptop in a dark room at 2:14 in the morning, with the sun up on its screen.  Its keys spell awake 1 and return.  The screen says your Mac stays awake for an hour.">
</picture></p>

Type `awake 1` on your Mac, and it stays awake for an hour, with the screen on.  That gives a big download, a backup, or an AI assistant time to finish while you're away from your desk.  When the hour is up, your Mac goes back to sleeping the way it usually does.

Awake is free, and it only works on a Mac.

**On this page:** [Four ways to use it](#four-ways-to-use-it) · [See it run](#see-it-run) · [Install it](#install-it) · [Close the lid](#close-the-lid) · [Everything you can type](#usage) · [What it changes on your Mac](#what-it-changes-on-your-mac) · [Remove it](#remove-it)

## Four ways to use it

If you don't have Awake yet, [install it](#install-it) first.

<p><picture>
  <source media="(max-width: 600px)" srcset="assets/ways-phone.svg">
  <img src="assets/ways.svg" width="840" alt="Four ways to use Awake.  With awake 1 or awake 1 unlock, the Mac and its screen stay on, and you don't need a password to start.  If you shut the lid, the Mac goes to sleep.  With awake 1 lid or awake 1 unlock lid, you can shut the lid.  The Mac stays on with its screen off, and it asks for your password when you start, until you run awake setup once.  Without unlock, the Mac may lock while you're away.  With unlock, it won't lock just because you're away.">
</picture></p>

The number is hours.  Use `.5` for 30 minutes, or `2`, `8`, or `24`.  If you type `awake` by itself, it asks you how long.

Sleeping and locking are different.  When your Mac goes to sleep, it pauses whatever it was doing.  When it locks, it keeps working, and it asks for your password when you come back.

## See it run

![A recording of Terminal.  Someone types awake 1, and a sun comes up over the window.  Awake says the Mac will stay awake for an hour, and gives the time it ends.  They type awake status, and it says how much time is left.  They type awake off.  Awake says the Mac can sleep normally now, and the sun goes down.](assets/demo.gif)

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

<p><picture>
  <source media="(max-width: 600px)" srcset="assets/lid-phone.svg">
  <img src="assets/lid.svg" width="840" alt="Three steps.  Set it up once: type awake setup, and enter your Mac password this once.  Shut the lid: type awake 1 lid, and your Mac keeps working for an hour.  Keep it plugged in.  Open it again: if the microphone doesn't come back on, Awake restarts the sound on your Mac.">
</picture></p>

`lid` changes a sleep setting for the whole computer, so your Mac asks for your password when you start it, and again if you stop it early.  If you'd rather type your password once, run the setup:

```sh
awake setup
```

After that, `lid` won't ask, and each session can run for up to 24 hours.

- **Plug it in.**  A closed Mac that's awake uses its battery much faster than a sleeping one.
- **The built-in microphone is off while the lid is closed.**  Your Mac does that, with or without Awake.  Plug in another microphone if you need to record.
- **Awake checks the microphone when you open the lid.**  Once in a while, a Mac doesn't bring it back.  Awake waits a few seconds, and if the microphone is still missing, it restarts your Mac's sound for you.  It does this while a `lid` session is running.

## Usage

<p><picture>
  <source media="(max-width: 600px)" srcset="assets/commands-phone.svg">
  <img src="assets/commands.svg" width="840" alt="How a command fits together.  Start with awake.  Add a number for how many hours.  Add unlock, and being away won't lock your Mac.  Add lid, and you can shut the lid.  The list under this picture has every command as text.">
</picture></p>

<details>
<summary>The same list as text</summary>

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

</details>

If you start a new session, it takes the place of the one that's running.  A `lid` session has to be stopped with `awake off` before you can start one without `lid`.

## What it changes on your Mac

- **`awake 1`** doesn't change any settings.  It runs `caffeinate`, a command that comes with every Mac.
- **`unlock`** tells your screen saver not to start, and puts your setting back when the time is up.  Your password settings stay the same.  While it's on, anybody who walks up to your Mac can use it.
- **`lid`** turns off sleep for the whole Mac, and turns it back on when the time is up.
- **`awake setup`** adds a small helper that can start and stop a `lid` session without your password.  It can't do anything else.

[Passwords and safety](docs/passwords-and-safety.md) covers every password prompt, everything that runs as an administrator, every file Awake adds, and what happens after a crash or a restart.

## Remove it

1. Type `awake off` to stop it.
2. If you ran `awake setup`, type `awake uninstall-helper`.  Do this before you remove Awake.
3. If you installed it with Homebrew, type `brew uninstall awake`.  If you used the one line, [these are the files to delete](docs/passwords-and-safety.md#remove-everything).

<p><a href="https://dancumberland.com"><picture>
  <source media="(max-width: 600px)" srcset="assets/footer-phone.svg">
  <img src="assets/footer.svg" width="840" alt="Made by Dan Cumberland.  See more at dancumberland.com.">
</picture></a></p>
