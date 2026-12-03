# Changelog

All notable changes to Swipe Back are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and versions follow [Semantic Versioning](https://semver.org/).

## [0.1.0] - 2026-12-03

The first version: two fingers across the touchpad go back or forward in any app.

### Added

- **Swipe back and forward.** Two fingers to the right go back, to the left forward, as the mouse's side buttons, or as <kbd>Alt</kbd>+<kbd>←</kbd> and <kbd>Alt</kbd>+<kbd>→</kbd> with *Action* on *Keys*.
- **One finger from the screen's edge.** On a touchscreen, one finger from the left or right edge toward the middle goes back, as on Android. An invisible strip 5 mm wide at each edge takes that touch, so the app never sees it. The pointer jumps to where the finger let go, and back goes there. *Touchpad* and *Touchscreen* turn each way on or off.
- **A swipe, not a scroll.** A swipe has to start sideways (*How level*: strict, normal or loose) and go far enough (*Sensitivity*, 15 to 60 mm). Moving back before you let go cancels it.
- **Quick flicks.** A short, fast swipe acts too (off, normal or strong).
- **From the edge only.** A setting: a swipe acts only when it starts at the touchpad's left or right edge, so a sideways scroll from the middle never does, in any app.
- **Where it works.** Every app but the ones left alone (by default the browsers with a swipe of their own), or only the apps you choose, with a picker of the open apps. It pauses in fullscreen, and does nothing when no app is focused (the desktop, the desktop menu's wallpapers, the launcher), where two fingers only scroll. A plugin's surface that asks for it, such as Shelf in the Island, takes the swipe too.
- **The bubble.** A bubble at the screen's edge comes out with your fingers, follows them a little up and down, and lights up once a release would act. Six styles: Expressive, Sling, Critter, Indicator, Drop and Comet.
- **Make it yours.** Size, colour (the accent, neutral greys or your own), line thickness, opacity, blur behind and reduce motion in every style, plus four or five knobs of each style's own.
- **Live preview.** The settings play a swipe in the chosen style, then follow your fingers. Nothing goes back while you try it there.
- **Settings page.** Sections for Gesture, Apps, Appearance and Help, a search field in English and French, and a reset per row, per style and for everything.
- **Anonymous report.** *Copy report* puts versions, states, settings and the last swipes as numbers on the clipboard, to paste in an issue.
- **Command line.** `dms ipc call swipeBack status` tells whether the touchpad is read, the focused app and the last ten swipes.

[0.1.0]: https://github.com/lung595/swipeBack/releases/tag/v0.1.0
