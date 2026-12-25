<p><picture>
  <source media="(prefers-reduced-motion: reduce) and (max-width: 600px)" srcset="assets/hero-phone-still.svg">
  <source media="(prefers-reduced-motion: reduce)" srcset="assets/hero-still.svg">
  <source media="(max-width: 600px)" srcset="assets/hero-phone.svg">
  <img src="assets/hero.svg" width="840" alt="Awake.  A laptop in a dark room at 2:14 in the morning, with the sun up on its screen.  Its keys spell awake, space, 1, and return.  The screen says your Mac stays awake, even with the lid closed.">
</picture></p>

With Awake, you type `awake 1`, and your Mac stays awake for an hour, even if you close the lid.  That gives a big download, a backup, or an AI assistant time to finish while you're away from your desk.  When the hour is up, your Mac goes back to sleeping the way it usually does.

Awake is free, and it only works on a Mac.

**On this page:** [Four ways to use it](#four-ways-to-use-it) · [See it run](#see-it-run) · [Install it](#install-it) · [Close the lid](#close-the-lid) · [Everything you can type](#everything-you-can-type) · [What it changes on your Mac](#what-it-changes-on-your-mac) · [Remove it](#remove-it)

## Four ways to use it

If you don't have Awake yet, [install it](#install-it) first.

<p><picture>
  <source media="(max-width: 600px)" srcset="assets/ways-phone.svg">
  <img src="assets/ways.svg" width="840" alt="Four ways to use Awake.  With awake 1 or awake 1 unlock, you can close the lid.  The Mac stays on with the lid open or closed.  Keep it plugged in.  You'll need your password each time, until you run awake setup once.  With awake 1 open or awake 1 unlock open, the Mac and its screen stay on, and you don't need a password.  If you close the lid, the Mac goes to sleep.  Without unlock, the Mac may lock while you're away.  With unlock, it won't lock itself while you're away, so anybody nearby can use it, but closing the lid may still lock it.">
</picture></p>

The number is how many hours you want, so `.5` is 30 minutes and `24` is a whole day.  If you type `awake` by itself, it asks you how long.

A closed Mac that's awake uses up its battery and can get hot, so plug it in, and keep it out of a bag.

When your Mac goes to sleep, it pauses whatever it was doing.  When it locks, it keeps working, and it asks for your password when you come back.

## See it run

![A drawing of Terminal that moves, with a laptop above it.  Someone types awake 1, and a sun comes up on the laptop's screen.  Awake says the Mac will stay awake for an hour, gives the time it ends, and says you can close the lid.  The lid closes, and the sun stays up.  The lid opens again.  They type awake status, and it says how much time is left.  The lid closes and opens once more.  Then they type awake off.  Awake says the Mac can sleep normally now, and the sun goes down.](assets/demo.gif)

These are the words Awake prints after you've run [the setup](#close-the-lid).  Until then, your Mac asks for your password first.

You can close the Terminal window, and Awake keeps going until the time is up.  To stop it sooner, type `awake off`.

## Install it

You'll use Terminal, an app that's already on your Mac.  You type a line, press Return, and your Mac does what the line says.

1. Open this page on the Mac you want to keep awake.  Press the Command key and the space bar together, and a search box opens.  Type **Terminal** and press Return.  A window opens, and it waits for you to type.
2. Copy this line, paste it into the window, and press Return.

   ```sh
   curl -fsSL https://raw.githubusercontent.com/dancumberland/awake/master/install.sh | bash
   ```

   If your Mac says **Possible malware, Paste blocked**, that's [a warning from Apple](https://support.apple.com/en-us/127377) for people who haven't used Terminal in a while.  It comes up whatever the line says.  You can [read what this line runs](install.sh), or ask somebody you trust to read it, and then click **Paste Anyway**.

3. Your Mac may ask for the password you use to log in, because you're adding a program.  The first time, it may also show a general warning from macOS that starts with `WARNING: Improper use of the sudo command`.  Nothing shows on the screen as you type the password, and Awake never sees it.  Press Return when you're done.  This only works if your account is an administrator on this Mac.
4. When you see a line that starts with `Installed awake`, it worked.  Type `awake 1` and press Return.  If your Mac asks for your password, type it again.  When Awake says `You can close the lid`, plug your Mac in and close it.

**If you already use Homebrew,** use these three lines instead.  Homebrew asks you to trust a new source before it installs from it, and the second line does that.

```sh
brew tap dancumberland/awake
brew trust dancumberland/awake
brew install awake
```

## Close the lid

A Mac laptop usually goes to sleep when you close it.  If you type `awake 1` first, it keeps working with the lid closed.

<p><picture>
  <source media="(max-width: 600px)" srcset="assets/lid-phone.svg">
  <img src="assets/lid.svg" width="840" alt="Three pictures.  Close the lid: type awake 1, enter your Mac password, and your Mac keeps working for an hour.  Keep it plugged in.  Open it again: the microphone goes off while the lid is closed.  If it stays off, awake status tells you how to fix it.  Skip the password: if you like, type awake setup once, and Awake won't ask for your password each time.">
</picture></p>

Awake changes a sleep setting for the whole computer, so your Mac asks for your password when you type `awake 1`, and again if you stop it early.  Before you close the lid, check that Awake says `You can close the lid`.  If you plan to leave the lid open, type `awake 1 open`, and you won't need your password.

If you'd rather not type your password each time, you can run the setup.  If Awake is on, type `awake off` first.  Then type this:

```sh
awake setup
```

Nothing shows on the screen as you type your password.  The setup can take up to half a minute, and it prints several lines.  When you see one that starts with `Installed for`, it worked.  After that, Awake won't ask for your password, and it can keep a closed Mac awake for up to 24 hours at a time.  If the setup stops with a message, [look here](docs/passwords-and-safety.md#if-the-setup-stops).  If you ran the setup before version 5, [replace the helper it added](docs/passwords-and-safety.md#updating).

- **Plug it in, and keep it out of a bag.**  A closed Mac that's awake runs at full power, so it can get hot and use up its battery.  Awake doesn't check your battery or how hot your Mac is.
- **Closing the lid may still lock your Mac,** even with `unlock`.  It keeps working while it's locked.
- **Your Mac turns off its built-in microphone while the lid is closed.**  Plug in another microphone if you need to record.  If the built-in one hasn't come back about ten seconds after you open the lid, type `awake status`, and it gives you a line to type.
- **If your Mac restarts or crashes while Awake is on,** open Terminal and type `awake off`.  If you haven't run the setup, your Mac may not go to sleep until you type `awake off`.
- **If your Mac doesn't have a lid,** as with an iMac or a Mac mini, `awake 1` won't ask for your password, and you can skip the setup.

<a id="usage"></a>

## Everything you can type

<p><picture>
  <source media="(max-width: 600px)" srcset="assets/commands-phone.svg">
  <img src="assets/commands.svg" width="840" alt="How a command fits together.  Start with awake.  Add a number for how many hours.  Add unlock, and your Mac won't lock itself while you're away.  Add open, and your Mac stays awake only with the lid open.  The list under this picture has every command as text.">
</picture></p>

<details>
<summary>The same list as text</summary>

| Type this | What it does |
| --- | --- |
| `awake 1` | Keeps your Mac awake for an hour, with the lid open or closed |
| `awake .5` | Keeps your Mac awake for 30 minutes |
| `awake 24` | Keeps your Mac awake for a day |
| `awake 1 unlock` | Keeps your Mac awake, and it won't lock itself while you're away |
| `awake 1 open` | Keeps your Mac awake with the lid open, and doesn't need your password |
| `awake 1 unlock open` | Does both |
| `awake` | Asks you how long, and you can answer `1`, or `1 unlock open` |
| `awake unlock` or `awake open` | Asks you how long, and adds that word for you |
| `awake status` | Tells you how much time is left |
| `awake off` | Stops Awake, and your Mac sleeps the way it usually does |
| `awake setup` | Asks for your password once, so you don't have to type it each time |
| `awake helper-status` | Tells you whether the setup is done |
| `awake uninstall-helper` | Undoes the setup |
| `awake --version` | Tells you which version you have |
| `awake --help` | Lists everything you can type |

</details>

If you start Awake again while it's already on, the new command replaces the old one.  To change to `open`, type `awake off` first.

In version 4, your Mac went to sleep if you closed the lid during `awake 1`.  Now it keeps running, so keep it out of a bag.  If you'd rather have it sleep, type `awake 1 open`.  You can still type the word `lid`, and it does the same thing as leaving it out.

## What it changes on your Mac

- **`awake 1`** turns off sleep for the whole Mac, and turns it back on when the time is up.  If Awake is still on when you open the lid, and the built-in microphone doesn't come back, Awake restarts your Mac's sound.  The sound cuts out for a moment, so a call or a recording can lose its audio.
- **`open`** leaves your sleep settings alone.  Awake runs `caffeinate`, a command that comes with every Mac, and your Mac still goes to sleep when you close the lid.
- **`unlock`** tells your screen saver not to start, and puts your setting back when the time is up.  Your password settings stay the same.  While it's on, anybody who walks up to your Mac can use it.
- **`awake setup`** adds a small helper that can start, stop, and check Awake without your password.  It also adds a check that runs about every five seconds, even when you aren't using Awake.  If Awake crashes or your Mac restarts while Awake is on, the check turns normal sleep back on.  Both stay on your Mac until you type `awake uninstall-helper`.

[Passwords and safety](docs/passwords-and-safety.md) covers when your Mac asks for your password, what runs as the administrator, the files Awake adds, and what happens after a crash or a restart.

## Remove it

1. Type `awake off` to stop it.
2. If you ran `awake setup`, type `awake uninstall-helper`.  Do this before you remove Awake.
3. If you installed it with Homebrew, type `brew uninstall awake`.  If you pasted the long line from this page, paste this one, and type your Mac password if it asks:

   ```sh
   sudo rm -r /usr/local/bin/awake /usr/local/libexec/awake
   ```

<p><a href="https://dancumberland.com"><picture>
  <source media="(max-width: 600px)" srcset="assets/footer-phone.svg">
  <img src="assets/footer.svg" width="840" alt="Made by Dan Cumberland.  See more at dancumberland.com.">
</picture></a></p>
