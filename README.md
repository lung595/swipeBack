<div align="center">

**Two fingers across the touchpad go back or forward in any app, for [Dux Modular Shell](https://github.com/duxlabs-dev/dux-shell) (DMS).**

Swipe right with two fingers and the app goes back, swipe left and it goes forward,
with a small bubble at the screen's edge that fills as you swipe.

[What it does](#what-it-does) · [Getting started](#getting-started) · [Usage](#usage) · [Settings](#settings) · [Privacy](#privacy) · [Troubleshooting](#troubleshooting) · [Roadmap](ROADMAP.md) · [Changelog](CHANGELOG.md)

</div>

> [!NOTE]
> **Version 0.1.0, not released yet.** Everything below works on the `main` branch. Tried with real fingers on one laptop only (niri, Fedora). Not in the [plugin browser](https://plugins.duxlabs.dev/) yet. Not tried: other compositors, a light theme, several screens.

## What it does

- **Back and forward everywhere.** File managers, settings, image viewers, DMS's own settings: any app that knows the mouse's back and forward buttons, or <kbd>Alt</kbd>+<kbd>←</kbd> and <kbd>Alt</kbd>+<kbd>→</kbd>.
- **One finger from the screen's edge, as on Android.** On a touchscreen, slide one finger from the left or right edge toward the middle to go back. The app below never sees that touch.
- **A swipe, not a scroll.** It acts only on a swipe that starts sideways and goes far enough. A vertical or slanted scroll never acts, and a quick flick acts even when it is short.
- **A bubble at the edge.** It comes out with your fingers, follows them a little up and down, lights up once a release would act, and goes back if you change your mind. Six styles to choose from, each with its own knobs.
- **Leaves alone what has its own swipe.** Browsers with a swipe of their own are left out by default, so a page never goes back twice. You pick the apps it leaves alone, or the only apps it works in.
- **Never where you scroll sideways in the shell.** On the desktop, in the desktop menu (its wallpapers), in the launcher or a DMS popout, two fingers only scroll.
- **Works in plugins that ask for it.** [Shelf](https://github.com/lung595/Shelf) in the Island goes back and forward in its places with the same swipe. Any plugin can ask for it, see [CONTRIBUTING](CONTRIBUTING.md#swipes-in-your-plugin).
- **Pauses in fullscreen**, where a game may use the side buttons.
- **Light.** Nothing is drawn at rest. It reads the touchpad and sends a button press, nothing more.

## Getting started

### Requirements

| Dependency | Version | Needed for |
| --- | --- | --- |
| [Dux Modular Shell](https://github.com/duxlabs-dev/dux-shell) | 2.1.0 or newer | Everything |
| `libinput` command | Any recent version (Fedora: `libinput-utils`, Debian and Ubuntu: `libinput-tools`, Arch: `libinput`) | Reading the two-finger swipe |
| Python 3 | Standard library only | Sending back and forward, and the bubble following your fingers up and down |
| Read access to the touchpad | A udev rule, see [step 2](#2-let-your-session-read-the-touchpad) | Everything |
| Write access to `/dev/uinput` | Often there already (Steam, KDE Connect), else see [step 3](#3-let-your-session-press-back-and-forward) | Sending back and forward |

Tested on niri. Other compositors that DMS supports should work, but have not been tried.

### 1. Install

> [!NOTE]
> Swipe Back is not in the [plugin browser](https://plugins.duxlabs.dev/) yet. Until it is, use the manual install below.

From the plugin browser: **Settings → Plugins**, search for **Swipe Back**, click *Install*. Or from a terminal:

```sh
dms plugins install swipeBack
```

<details>
<summary>Manual install</summary>

```sh
git clone https://github.com/lung595/swipeBack ~/.config/dms/plugins/swipeBack
```

Then click **Settings → Plugins → *Scan for plugins***.
</details>

### 2. Let your session read the touchpad

> [!IMPORTANT]
> **The touchpad is root's to read until you allow it once.** Without this rule nothing happens, and Swipe Back's settings say so at the top.

```sh
echo 'ACTION!="remove", SUBSYSTEM=="input", KERNEL=="event*", ENV{ID_INPUT_TOUCHPAD}=="1", TAG+="uaccess"' | sudo tee /etc/udev/rules.d/70-touchpad-uaccess.rules
sudo udevadm control --reload && sudo udevadm trigger -s input -c change
```

Then `dms restart`. The rule opens the touchpad only, to the user at the seat. The keyboard stays closed.

### 3. Let your session press back and forward

Check first: `test -w /dev/uinput && echo ok`. If it prints `ok`, skip this step. Otherwise:

```sh
echo 'KERNEL=="uinput", SUBSYSTEM=="misc", OPTIONS+="static_node=uinput", TAG+="uaccess"' | sudo tee /etc/udev/rules.d/70-uinput-uaccess.rules
sudo udevadm control --reload && sudo udevadm trigger -c change /dev/uinput
```

> [!WARNING]
> With this rule, any program you run can create a virtual keyboard or mouse. Steam's and KDE Connect's packages add the same rule.

### 4. Enable

In **Settings → Plugins**, turn **Swipe Back** on.

### 5. First steps

1. Put two fingers on the touchpad and move them **to the right**: the bubble comes out of the left edge. Let go once it lights up, and the app goes back.
2. Move them **to the left** to go forward.
3. Move them back before you let go and nothing happens.
4. Open Swipe Back's settings, **Appearance**: the preview plays a swipe, then follows your fingers. Nothing goes back while you try it there.

## Usage

| Gesture | What it does |
| --- | --- |
| Two fingers to the right, about 3 cm | Back |
| Two fingers to the left, about 3 cm | Forward |
| A quick flick either way, under 1 cm | The same, when *Quick flicks* is on |
| Two fingers up or down, or slanted | Nothing: a scroll |
| Moving back before you let go | Nothing |
| With *From the edge only*: two fingers to the right from the touchpad's left edge, or to the left from its right edge | Back or forward; from the middle, nothing |
| One finger from the touchscreen's left or right edge toward the middle | Back, at the window where the finger lets go |
| One finger along the edge, or back out | Nothing |

The swipe works over the focused app, and over a plugin's surface that asks for it, such as Shelf in the Island. It does nothing when no app is focused (the desktop, the desktop menu, the launcher, a DMS popout), in a fullscreen window, or in an app left alone.

With *Action* on *Mouse buttons* (the default), back and forward go to the window under the pointer, as a mouse's side buttons would. After a swipe on the touchscreen, the pointer first jumps to where the finger let go, so back goes to that window.

The touchscreen swipe needs an invisible strip 5 mm wide at each side of every screen. A touch that starts there goes to Swipe Back, not to the app below. The strip catches the mouse too: a click in those 5 mm does nothing. Turn *Touchscreen* off to give the edges back. The strips are there only when a touchscreen is plugged in and the swipe is not paused. On *Keys* they go to the focused window as <kbd>Alt</kbd>+<kbd>←</kbd> and <kbd>Alt</kbd>+<kbd>→</kbd>, for apps that ignore the side buttons.

### Command line

```sh
dms ipc call swipeBack status
```

One line of JSON: whether it is on or paused, whether the touchpad is read and the buttons can be pressed, the focused app, the bubble style, and the last ten swipes as numbers (length in mm, speed in mm/s, what they did).

## Settings

A search field at the top finds any setting, in English or French. A changed row has its own reset, each style has *Reset this style*, and *Help* has *Reset everything*.

| Section | Settings |
| --- | --- |
| **Gesture** | *Swipe to go back* (on or off) · *Touchpad* and *Touchscreen*, each on or off · *Sensitivity*: how far the fingers travel, 15 to 60 mm, 30 by default · *Quick flicks*: off, normal or strong · *How level*: how sideways a swipe must start, strict, normal or loose · *From the edge only*: a swipe acts only when it starts at the touchpad's left or right edge · *Swap directions* · *Swipe forward too* |
| **Apps** | *Where it works*: every app but some, or only some · *Apps left alone* (by default Firefox, LibreWolf, Zen, Floorp and Waterfox, which have their own swipe) · *Only in these apps* · *Pause in fullscreen* · *Action*: mouse buttons or keys |
| **Appearance** | *Show the bubble* · *Bubble style* · *Bubble size*: small, normal or large · *Bubble colour*: the theme's accent, neutral greys or your own · *Line thickness* · *Opacity* · *Blur behind* (needs blur on in the shell's settings) · *Reduce motion* · the chosen style's own knobs, with a live preview and *Reset this style* |
| **Help** | The command that shows what the plugin sees · *Anonymous report*: copy a report for a bug · *Reset everything*, after one question |

### Bubble styles

| Style | What it does | Its own knobs |
| --- | --- | --- |
| **Expressive** (default) | A ring fills as you swipe, then turns into a cookie with a little pop | Armed shape (cookie, flower, clover, sun, circle) · Pop · Turn · Ring |
| **Sling** | The edge is an elastic you draw back; let go and it flings the bubble out | Elastic length · Membrane · Tension · Fling speed · Twang |
| **Critter** | A shy little shape peeks out, bristles, then hops free and rolls home | Eyes · Shyness · Bounce · Roll home · Head shake |
| **Indicator** | Shapes click round as you swipe while a wave fills the screen edge | Armed arrow (shape or icon) · Shapes · Edge line · Wave height · Release pulse |
| **Drop** | A drop of liquid pulled from the edge until its neck snaps | Viscosity · Neck · Ripple · Gloss · Relief |
| **Comet** | An orb of light with a trail of sparks, and a burst when it goes | Glow · Light reach · Sparks · Trail · Burst |

With *Reduce motion* every style becomes the same still bubble: it fades in at the edge, its ring fills, and it lights up once a release would act.

## Privacy

- **No network access, no telemetry.** Nothing leaves your machine.
- **Programs Swipe Back starts**, each with a fixed list of arguments:
  - while it is on: `libinput debug-events`, which prints the events of the devices your session can open (with the rule above, the touchpad). Swipe Back keeps only the touchpad's two-finger scroll lines and its name;
  - while it is on: `python3 scripts/fingers.py /dev/input/eventN` on the touchpad, which reads how high two fingers are on it, so the bubble can follow them. It never grabs the touchpad, so your scrolling goes on as usual;
  - while it is on: `python3 scripts/inject.py`, a virtual mouse and keyboard that presses only back, forward, <kbd>Alt</kbd>+<kbd>←</kbd> and <kbd>Alt</kbd>+<kbd>→</kbd>;
  - when you press *Copy report*: `dms version`, `niri --version`, `libinput --version` and `dms ipc call swipeBack status`, then `wl-copy --sensitive` (or DMS's clipboard) with the report on its standard input.
- **The report** holds versions, states, your settings and the last ten swipes as numbers. It never holds an app's name. It stays on your PC until you paste it.
- **Written to disk** by DMS, on this machine only: your settings.

## Troubleshooting

| Problem | Solution |
| --- | --- |
| Nothing happens, and the settings say no touchpad can be read | Add the rule in [step 2](#2-let-your-session-read-the-touchpad), then `dms restart` |
| The bubble shows but the app does not go back | `dms ipc call swipeBack status`: if `"buttons":false`, see [step 3](#3-let-your-session-press-back-and-forward). If it is `true`, the app may ignore the side buttons: set *Action* to *Keys* |
| A browser goes back twice | It has a swipe of its own: add it to *Apps left alone* |
| It fires while I scroll sideways in an app | A sideways scroll and a swipe are the same move: turn on *From the edge only* and start a swipe at the touchpad's edge, or add that app to *Apps left alone* |
| A click at the very edge of the screen does nothing | The touchscreen swipe's strip is there: turn *Touchscreen* off if you have no use for it |
| A short swipe goes back when I did not mean it | Turn *Quick flicks* off, or raise *Sensitivity* |
| A swipe in a game presses back | Keep *Pause in fullscreen* on, or add the game to *Apps left alone* |
| Settings changed in the file are not taken | `dms restart` (a plugin reload keeps old files of its subfolders) |

To report a problem: *Help*, *Anonymous report*, *Copy report*, then paste it in a [new issue](https://github.com/lung595/swipeBack/issues/new?template=bug.yml).

## Documentation

| File | Content |
| --- | --- |
| [CHANGELOG.md](CHANGELOG.md) | What changed in each version |
| [ROADMAP.md](ROADMAP.md) | What comes next, in order |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Architecture, the bubble style contract, tests and release process |

## Credits

The swipe rule (a horizontal lock on the first events, then travel plus a short look ahead at the speed) follows the idea of Firefox's swipe tracker, no code. The settings page, its search and the report come from [Sands](https://github.com/lung595/Sands). Several styles use DMS's Material 3 shapes.

## License

[MIT](LICENSE) © lung595
