.pragma library

// Two fingers across the touchpad, told from what `libinput debug-events` prints: right goes
// back, left forward, Firefox's way. The rule is Shelf's (ui/ShelfFace.qml swipeWheel and
// swipeDone), with the fingers' real leaving in place of its timer. Pure, so
// tests/swipe.test.js replays recorded lines through it.

// libinput's finger-scroll units in a millimetre of finger travel (35 mm read as 350.7)
const perMm = 10;
// The travel that tells a sideways gesture from a scroll, in those units
const start = 12;
// How level a sideways start must be, the "angle" setting: dy × this ≥ dx is a scroll
// (strict 18°, normal 27°, loose 45°)
const ANGLE = { strict: 3, normal: 2, loose: 1 };
// A quick flick, the "flick" setting: the share of the reach it needs, at a speed that would
// cover the whole reach within this many seconds
const FLICK = { off: null, normal: { part: 1 / 4, within: 0.2 }, strong: { part: 1 / 6, within: 0.3 } };

// A finger-scroll line as { t, dx, dy, stop }: seconds since libinput started, the fingers'
// way (+ right, + down: this reader leaves natural scrolling off), stop once they left.
// Any other line is null.
function parse(line) {
    const m = /POINTER_SCROLL_FINGER\s+(?:\d+\s+)?\+(\d+\.\d+)s\s+vert (-?[\d.]+)\/\S+ horiz (-?[\d.]+)\/\S+/.exec(line);
    if (!m)
        return null;
    const dx = Number(m[3]), dy = Number(m[2]);
    return { t: Number(m[1]), dx: dx, dy: dy, stop: dx === 0 && dy === 0 };
}

// The stretch of time, in s, the fingers' speed is taken over: one event's alone jitters, as
// libinput's come at uneven times (a real 270 mm/s flick read as 6 mm/s on its last event)
const span = 0.05;

// x: how far the fingers went, + to the right; lock: 1 once the gesture is sideways, -1 once
// it is a scroll, 0 before it is told; trail: { t, x } of the last events, the first of them
// `span` before the last when the gesture is that long
function fresh() {
    return { x: 0, lock: 0, seen: 0, trail: [] };
}

// The fingers' speed the way they went, units/s, as they leave at time t: 0 if they rested
// before (a pause takes the flick out), below 0 if they were turning back
function speed(s, t) {
    const a = s.trail[0], b = s.trail[s.trail.length - 1];
    if (!b || t - b.t > 0.1 || b.t === a.t)
        return 0;
    return (b.x - a.x) / (b.t - a.t) * Math.sign(s.x);
}

// A release at time t would act: the fingers went the reach, or (FLICK.normal) a quarter of
// it at a speed that would cover it all in 0.2 s: a quick swipe is a meant one, a slow short
// one a hesitation. The bubble's armed look while they are on, feed's verdict once they left.
// tune: { flick, angle } as the settings name them, each "normal" when left out.
function ready(s, t, reach, tune) {
    const flick = FLICK[tune?.flick] !== undefined ? FLICK[tune.flick] : FLICK.normal;
    const v = speed(s, t), far = Math.abs(s.x);
    const quick = flick !== null && far >= reach * flick.part && v >= reach / flick.within;
    return s.lock === 1 && s.x !== 0 && v >= 0 && (far >= reach || quick);
}

// Takes one event into the state. "" while the fingers are on; once they left, "back",
// "forward", or "none" (too short, turning back, or a scroll), and the state is fresh again.
function feed(s, ev, reach, tune) {
    if (ev.stop) {
        const go = ready(s, ev.t, reach, tune), way = Math.sign(s.x);
        Object.assign(s, fresh());
        return go ? (way > 0 ? "back" : "forward") : "none";
    }
    if (s.lock === 0) {
        s.seen += Math.abs(ev.dx) + Math.abs(ev.dy);
        // Sideways is within 27° of level by default: a scroll down a list often starts slanted
        // (real fingers, tests/fixtures/diagonal.txt), and libinput sends a level swipe with dy 0
        if ((ANGLE[tune?.angle] ?? ANGLE.normal) * Math.abs(ev.dy) >= Math.abs(ev.dx))
            s.lock = -1;
        else if (s.seen > start)
            s.lock = 1;
    }
    if (s.lock !== 1)
        return "";
    s.x += ev.dx;
    s.trail.push({ t: ev.t, x: s.x });
    while (s.trail.length > 2 && ev.t - s.trail[1].t >= span)
        s.trail.shift();
    return "";
}

// One finger from a screen edge, Android's way (its EdgeBackGestureHandler): the same lock, reach
// and flick as two fingers, but only inward counts, and both edges go back. side: -1 the left
// edge's strip, +1 the right one's. ev as parse gives it, in the same units (perMm a millimetre
// on the screen). "" while the finger is on, then "back" or "none".
// A screen reports the finger to the pixel, so its first moves are steps of 1 px either way:
// the way is told from the whole move since it came down, once it is `slop` long (Android's
// touch slop), and a sideways one is anything closer to level than to upright (Android's dx > dy).
var slop = 2 * perMm;
// The share of the touchpad's reach a finger on the screen must pull: 30 mm there is 12 here
var touchShare = 0.4;
function touch(s, ev, reach, tune, side) {
    if (!ev.stop && s.lock === 0) {
        s.pre = { dx: (s.pre?.dx ?? 0) + ev.dx, dy: (s.pre?.dy ?? 0) + ev.dy };
        if (Math.hypot(s.pre.dx, s.pre.dy) < slop)
            return "";
        ev = { t: ev.t, dx: s.pre.dx, dy: s.pre.dy, stop: false };
        tune = { flick: tune?.flick, angle: "loose" };
    }
    const way = Math.sign(s.x);
    const end = feed(s, ev, reach, tune);
    if (end === "")
        return "";
    return end !== "none" && way === -side ? "back" : "none";
}

// The focused app is one the user left out: `list` is app ids, or parts of one, between
// commas or spaces ("librewolf" also covers its Flatpak's io.gitlab.librewolf-community)
function skips(appId, list) {
    const id = appId.toLowerCase();
    return id !== "" && list.toLowerCase().split(/[\s,]+/).some(part => part !== "" && id.includes(part));
}

// The edge-only swipe: fingers going right (+1) must come down in the left fifth of the
// touchpad, going left (-1) in the right fifth, `at` being where they came down, 0 its left
// edge. A sideways scroll from the middle then never acts. Unknown `at` (no finger reader):
// any start, as without the setting.
var EDGE = 0.2;
function fromEdge(at, way) {
    if (typeof at !== "number" || isNaN(at))
        return true;
    return way > 0 ? at <= EDGE : way < 0 ? at >= 1 - EDGE : false;
}

// The swipe may act over the focused app: mode "only" takes the apps of `only` alone, any
// other mode all but those of `excluded`. With no app focused (the desktop, or a shell surface
// that took the keyboard: a menu, the launcher), the same two fingers scroll sideways (the
// wallpapers of the desktop menu) and there is nothing to go back in, unless `shell`: a
// plugin's surface that goes back and forward with the side buttons is open (Shelf).
function allows(appId, mode, excluded, only, shell) {
    if (appId === "")
        return shell === true && mode !== "only";
    return mode === "only" ? skips(appId, only) : !skips(appId, excluded);
}

// What a swipe's end stands for with the user's settings: back and forward swapped when
// inverted, forward dropped when it is turned off. "" and "none" stay as they are.
function act(end, invert, forward) {
    if (end !== "back" && end !== "forward")
        return end;
    const a = invert === (end === "back") ? "forward" : "back";
    return a === "forward" && !forward ? "none" : a;
}
