# Contributing to Swipe Back

Notes for anyone working on the code. To use Swipe Back, read the [README](README.md) instead.

## Contents

- [Development setup](#development-setup)
- [Architecture](#architecture)
- [Project layout](#project-layout)
- [Bubble styles](#bubble-styles)
- [Swipes in your plugin](#swipes-in-your-plugin)
- [Tests](#tests)
- [House rules](#house-rules)
- [Conventions](#conventions)
- [Releasing a version](#releasing-a-version)

## Development setup

```sh
git clone https://github.com/lung595/swipeBack ~/.config/dms/plugins/swipeBack
git -C ~/.config/dms/plugins/swipeBack checkout dev
```

Then **Settings → Plugins → *Scan for plugins***, turn **Swipe Back** on, and add the touchpad rule of the [README](README.md#2-let-your-session-read-the-touchpad).

> [!IMPORTANT]
> `dms ipc call plugins reload swipeBack` reloads only `SwipeBack.qml`. After a change to any file under `core/`, `ui/` or `components/`, or to the settings in `~/.config/dms/plugin_settings.json`, run `dms restart`, or Quickshell keeps the old copy.

Useful while working:

```sh
dms ipc call swipeBack status      # JSON: on, paused, touchpad read, buttons ready, focused app, style, last ten swipes
libinput debug-events --device /dev/input/eventN   # the lines SwipeBack.qml reads; save some as a test fixture
```

You need Dux Modular Shell 2.1.0 or newer, `gjs` for the unit tests, Python 3 for the finger reader's test, `qml-qt6` for the QML test, and `qsb-qt6` to rebuild a shader.

## Architecture

```
libinput debug-events ──► SwipeBack.qml ──► core/Swipe.js (feed: "", then back / forward / none)
                              │   ▲                    │
scripts/fingers.py ── y mm ───┘   │                    ▼
                                  │            scripts/inject.py ──► BTN_SIDE / BTN_EXTRA, or Alt+←/→
                                  ▼
                            ui/Edge.qml ──► ui/Stage.qml ──► ui/<style>/SwipeBubble.qml
```

- **`SwipeBack.qml`** is the daemon. It runs `libinput debug-events`, keeps the touchpad's `POINTER_SCROLL_FINGER` lines, feeds them to `core/Swipe.js`, and writes the verdict to `scripts/inject.py`'s standard input. It knows the focused app from `ToplevelManager.activeToplevel` and pauses when the plugin is off, the window is fullscreen, no app is focused, or the app is left alone.
- **`core/Swipe.js`** is pure logic, with no QML: parsing a line, the horizontal lock (`ANGLE`), the travel and the flick rule (`FLICK`, speed over the last 50 ms), `ready()` for the bubble's lit state, `allows()` for the apps, `act()` for swap and forward. Everything a swipe decides is here and tested.
- **`scripts/fingers.py`** reads the touchpad's own events (never grabbing it) and prints the two fingers' mean height in mm, since libinput's scroll lock drops the vertical move of a sideways swipe. The bubble's `drift` comes from it.
- **`scripts/inject.py`** is a uinput virtual mouse and keyboard. It reads `back`, `forward`, `key back` or `key forward` lines and presses the matching buttons or keys.
- **`ui/Edge.qml`** is the overlay window at the screen's edge, sized by what the style asks for, with the compositor blur behind the style's `blurRect`.
- **`ui/Stage.qml`** loads the chosen style and binds its inputs from the swipe and the settings, in the overlay and in the settings' preview alike.
- **`SwipeBackSettings.qml`** holds the touchpad notice and `components/settings/SettingsPage.qml`, the page ported from Sands. `components/settings/Sections.js` lists every setting: key, section, label, help, search words and default.

The settings' preview is a rehearsal: while it is shown and the settings window is focused, the daemon reads and tells the swipe as ever, but injects nothing and shows no overlay.

## Project layout

```
SwipeBack.qml               the daemon: reader, finger reader, injector, overlay, IPC
SwipeBackSettings.qml       the settings: touchpad notice, then the page
core/Swipe.js               the swipe rule, pure
scripts/
  inject.py                 uinput: back, forward, Alt+Left, Alt+Right
  fingers.py                two fingers' height on the touchpad
ui/
  Edge.qml                  the overlay window
  Stage.qml                 loads a style, binds its inputs, the opacity of styles that leave it
  Styles.js                 the styles in order, their knobs, saved keys and values
  Motion.qml, Plain.qml     shared: easing, and the reduce-motion bubble
  <style>/SwipeBubble.qml   one style
  <style>/Knobs.js          its own knobs
  <style>/*.frag(.qsb)      its shader, when it has one
components/settings/        the settings page (rail, search, rows, preview, report)
tests/                      gjs and Python tests, recorded libinput fixtures, QML tests in qml/
```

## Bubble styles

A style is a folder in `ui/` with a `SwipeBubble.qml` and a `Knobs.js`, listed in `ui/Styles.js`.

**Inputs**, bound by `ui/Stage.qml`:

| Property | What it is |
| --- | --- |
| `t` | How far the fingers went, the reach being 1 |
| `live` | The fingers are on |
| `fromRight`, `forward` | The edge it comes from, and the way the arrow points |
| `outcome` | `""` while the fingers are on, then `"back"`, `"forward"` or `"none"` |
| `armed` | A release now would act (quick flicks included) |
| `drift` | How far the fingers wandered up (-1) or down (+1) since the swipe began, eased: a light follow |
| `sizeScale` | 0.8, 1 or 1.3 |
| `tint`, `onTint` | The colour that stands out and the colour drawn on it |
| `stroke` | Line thickness, 0.5 to 2.5, 1 as designed |
| `fillOpacity` | 0.2 to 1 |
| `blur` | The compositor blurs behind `blurRect` |
| `reduceMotion` | Stand at the edge, fade and fill, as `ui/Plain.qml` |
| `tweaks` | The style's own knobs, `{ key: value }`, always filled |

**Outputs**:

| Property | What it is |
| --- | --- |
| `shown` | Above 0 while anything of it is on screen |
| `stageWidth`, `stageHeight` | The room it asks for at its edge; a height of 0 is the whole edge |
| `handles` | The common knobs it draws itself: `"fillOpacity"`, `"blur"`. Stage fades a style that leaves out `"fillOpacity"` as a whole; a style that leaves out `"blur"` gets none |
| `blurRect`, `blurRadius` | The round rectangle to blur behind, inside the bubble only; an empty rect for none |

A knob in `Knobs.js` is `{ key, label, help, words, kind, default, ... }`, with `kind` one of `slider` (min, max, step, unit), `toggle` or `choice` (options). The full rules are at the top of `ui/Styles.js`. The defaults give the style's designed look.

Shaders are rebuilt with the line at the top of each `.frag`, for example:

```sh
qsb-qt6 --qt6 -o ui/drop/drop.frag.qsb ui/drop/drop.frag
```

Commit the `.frag` and its `.qsb` together.

## Swipes in your plugin

With no app focused (a shell surface has the keyboard), the swipe does nothing, since the desktop menu and the launcher scroll sideways with the same two fingers. A plugin whose surface goes back and forward with the mouse's side buttons can ask for the swipe while that surface is open: give its daemon

```qml
// True while the surface is open: Swipe Back swipes here although no app has the keyboard
readonly property bool takesSideButtons: panel.visible
```

`SwipeBack.qml` reads `takesSideButtons` on every plugin daemon (`PluginService.pluginDaemonInstances`). With *Action* on *Mouse buttons*, the press goes to the surface under the pointer, as a mouse's would. Shelf does this for its Island face and its window. The setting *Only in these apps* never takes such a surface.

## Tests

```sh
sh tests/run.sh
```

It runs every `tests/*.test.js` with `gjs` (the swipe on recorded fixtures, every style's knobs and outputs, the settings' table, search and report), `tests/fingers.test.py`, and `tests/qml/*.test.qml` offscreen with `qml-qt6` against the stand-ins in `tests/qml/imports` (the blur `ui/Stage.qml` and `ui/Plain.qml` give; skipped without `qml-qt6`). It must pass before a commit. A new swipe case gets a real recording in `tests/fixtures/`, made with `libinput debug-events --device /dev/input/eventN`.

## House rules

- **Theme tokens only.** Colours, radii, spacing, fonts and durations come from DMS's `Theme`; no hard-coded colour or duration.
- **Never restyle DMS's own buttons, fields or cards.** The settings use DMS's widgets as they are.
- **Nothing drawn at rest.** A style animates only while it is shown; a looping motion stops with it.
- **Argv, not shell strings.** Every program starts with an argument array.
- **Privacy.** The status and the report hold states and numbers, never an app's name or a window title.
- **Check a look in real QML**, on a real screen, never in a drawing of it.

## Conventions

- Commits follow [Conventional Commits](https://www.conventionalcommits.org/): `feat:`, `fix:`, `docs:`, `test:`, `refactor:`, `chore:`.
- Work happens on `dev`; `main` holds releases.
- Every user-facing change gets a line under `## Unreleased` in [CHANGELOG.md](CHANGELOG.md), written for users.
- User-facing names: Dux Modular Shell (DMS).

## Releasing a version

1. Bump `version` in `plugin.json`.
2. In [CHANGELOG.md](CHANGELOG.md), move `Unreleased` under the new version with today's date.
3. Run `sh tests/run.sh`.
4. Commit, merge into `main`, then tag: `git tag v<version> && git push --tags`.
