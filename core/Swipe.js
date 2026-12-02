.pragma library

// Two fingers across the touchpad, told from what `libinput debug-events` prints: right goes
// back, left forward, Firefox's way. The rule is Shelf's (ui/ShelfFace.qml swipeWheel and
// swipeDone), with the fingers' real leaving in place of its timer. Pure, so
// tests/swipe.test.js replays recorded lines through it.

// libinput's finger-scroll units in a millimetre of finger travel (35 mm read as 350.7)
const perMm = 10;
// The travel that tells a sideways gesture from a scroll, in those units
const start = 12;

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

// x: how far the fingers went, + to the right; lock: 1 once the gesture is sideways, -1 once
// it is a scroll, 0 before it is told; speed: the last event's, units/s; at: its time
function fresh() {
    return { x: 0, lock: 0, seen: 0, speed: 0, at: -1 };
}

// Takes one event into the state. "" while the fingers are on; once they left, "back",
// "forward", or "none" (too short, turning back, or a scroll), and the state is fresh again.
// A quick flick counts too (Firefox's SwipeTracker: way gone + 0.05 s of speed past the reach).
function feed(s, ev, reach) {
    if (ev.stop) {
        const way = Math.sign(s.x);
        // Fingers that rested before they left have no speed any more
        const speed = ev.t - s.at > 0.1 ? 0 : s.speed * way;
        const go = s.lock === 1 && way !== 0 && speed >= 0 && Math.abs(s.x) + 0.05 * speed >= reach;
        Object.assign(s, fresh());
        return go ? (way > 0 ? "back" : "forward") : "none";
    }
    if (s.lock === 0) {
        s.seen += Math.abs(ev.dx) + Math.abs(ev.dy);
        if (Math.abs(ev.dy) >= Math.abs(ev.dx))
            s.lock = -1;
        else if (s.seen > start)
            s.lock = 1;
    }
    if (s.lock !== 1)
        return "";
    s.speed = s.at >= 0 ? ev.dx / Math.max(0.008, ev.t - s.at) : 0;
    s.at = ev.t;
    s.x += ev.dx;
    return "";
}

// The focused app is one the user left out: `list` is app ids, or parts of one, between
// commas or spaces ("librewolf" also covers its Flatpak's io.gitlab.librewolf-community)
function skips(appId, list) {
    const id = appId.toLowerCase();
    return id !== "" && list.toLowerCase().split(/[\s,]+/).some(part => part !== "" && id.includes(part));
}
