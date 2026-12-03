# Roadmap

Ideas, not promises, and no dates. The sections below come in this order, each one built, tested and reviewed before the next. A ticked item works on the `dev` branch. Swipe Back stays local: no network, ever.

## The swipe

- [x] Two fingers to the right go back, to the left forward, read from `libinput debug-events`, in any app that knows the mouse's side buttons.
- [x] A swipe, not a scroll: a horizontal lock on the first events, at strict, normal or loose (*How level*). A vertical or slanted scroll never acts.
- [x] *Sensitivity*: how far the fingers travel, 15 to 60 mm.
- [x] Quick flicks: a short, fast swipe acts too, with a speed read over the last 50 ms (off, normal or strong).
- [x] Moving back before you let go cancels.
- [x] *Swap directions* and *Swipe forward too*.
- [x] *Action*: mouse side buttons to the window under the pointer, or <kbd>Alt</kbd>+<kbd>←</kbd> / <kbd>Alt</kbd>+<kbd>→</kbd> to the focused window.
- [x] Nothing when no app is focused: the desktop, the desktop menu and its wallpapers, the launcher, DMS's popouts.
- [x] Tests on real recorded swipes, scrolls and flicks.
- [x] *From the edge only*, as a choice: a swipe acts only when it starts near the left or right edge of the touchpad, so a sideways scroll from the middle never acts in any app.
- [x] One finger from the touchscreen's left or right edge goes back, Android's way, through an invisible strip at each edge that keeps the touch from the app.
- [ ] Touchscreen: try with real fingers (strip width, reach in mm of screen), and a touchscreen plugged in after the shell started.
- [ ] Read the touchpad alone (`libinput debug-events --device`), not every device the session can open.
- [ ] A different *Sensitivity* per app.

## Apps

- [x] *Apps left alone*, with the browsers that have their own swipe by default, and *Only in these apps*.
- [x] A picker of the open apps for both lists.
- [x] *Pause in fullscreen*.
- [ ] Find the apps that ignore the side buttons and offer *Keys* for them alone.

## The bubble

- [x] A bubble at the screen's edge that comes out with the fingers, lights up once a release would act, and goes back on a cancel.
- [x] It follows the fingers a little up and down, read from the touchpad itself (`scripts/fingers.py`), since libinput drops that move from a sideways scroll.
- [x] Six styles: Expressive, Sling, Critter, Indicator, Drop and Comet.
- [x] Size, colour (accent, neutral or your own), line thickness, opacity, blur behind, reduce motion, in every style.
- [x] Four or five knobs of its own in each style, a live preview that plays a swipe then follows your fingers, and a reset per row, per style and for the whole plugin.
- [x] Nothing goes back while you try a swipe in the settings preview.
- [x] Sling: an opacity of its own for the membrane between the edge and the elastic, 0 for none; the common *Opacity* thins the bubble only.
- [ ] Sling: cut the membrane out under the bubble, so a thin or blurred bubble shows what is behind, not the membrane.
- [ ] Drop and Comet: check the new default look (Drop's relief, Comet's glow) with real fingers, or put the old look back by default.
- [ ] Check every style on a light theme and on a light or white window.
- [ ] Several screens: the bubble on the screen with the pointer.

## Settings

- [x] Sands' page: a section rail (Gesture, Apps, Appearance, Help), a search field in English and French, one section at a time.
- [x] An anonymous report to paste in an issue: versions, states, settings and the last swipes as numbers, never an app's name.
- [x] A notice when the touchpad cannot be read, with the rule to add.
- [ ] A notice when `/dev/uinput` cannot be written, with its rule.
- [ ] French translations of the settings.

## Release

- [ ] A hero GIF and pictures of the six styles in this README.
- [ ] A user guide (`docs/GUIDE.md`).
- [ ] Tried on Hyprland and Sway.
- [ ] Version 1.0.0, then the [plugin browser](https://plugins.duxlabs.dev/).
