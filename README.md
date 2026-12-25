<!-- HERO -->

Type `awake 1` on your Mac, and it stays awake for an hour.  That gives a big download, a backup, or an AI assistant time to finish while you're away from your desk.  When the hour is up, your Mac goes back to sleeping the way it usually does.

Awake is free, and it only works on a Mac.

## Choose how you want it to work

<!-- MODES -->

You can copy any of these:

```sh
awake 1               # stay awake for an hour
awake 1 unlock        # stay awake, and don't lock while nobody's at the keyboard
awake 1 lid           # stay awake with the lid closed
awake 1 unlock lid    # both
```

The number is hours.  Use `.5` for 30 minutes, or `2`, `8`, or `24`.  If you type `awake` with no number, it asks you how long.

## See it run

<!-- DEMO -->

You can close the Terminal window, and Awake keeps going until the time runs out.  If you'd like to stop sooner, type `awake off`.

## Install it

You'll use Terminal, an app that's already on your Mac.  You type a line in it, press Return, and the Mac does what the line says.

1. Press the Command key and the space bar together, type **Terminal**, and press Return.  A window opens with a blinking cursor.
2. Copy the line below, paste it into that window, and press Return.

   ```sh
   curl -fsSL https://raw.githubusercontent.com/dancumberland/awake/master/install.sh | bash
   ```

3. Your Mac may ask for your password, because you're adding a program.  Nothing shows up while you type it.  Press Return when you're done.
4. Type `awake 1` and press Return.

**If you use Homebrew,** these three lines install it instead.  Homebrew asks you to trust a new source before it installs from it, and the second line does that.

```sh
brew tap dancumberland/awake
brew trust dancumberland/awake
brew install awake
```

## Close the lid

<!-- LID -->

A Mac laptop goes to sleep when you close it.  If you add the word `lid`, it keeps working.

Your Mac asks for your password each time, because it's changing a setting for the whole computer.  If you'd rather type it once, run the setup:

```sh
awake setup
```

After that, `lid` won't ask for your password, and each session can run for up to 24 hours.

- **Plug it in.**  A closed Mac that's awake uses its battery much faster than a sleeping one.
- **The built-in microphone and camera are off while the lid is closed.**  macOS does that on every Mac laptop.  If you need to record, plug in another microphone.
- **When you open the lid, Awake checks the microphone.**  Now and then a Mac forgets to turn it back on.  Awake waits a few seconds, and if the microphone is still missing, it restarts the Mac's sound system for you.

## Usage

<!-- COMMANDS -->
