// core/Swipe.js on what `libinput debug-events` really printed (tests/fixtures, recorded on
// libinput 1.32 from a scripted virtual touchpad: the file name tells the fingers' path).
// Run: gjs tests/swipe.test.js (or sh tests/run.sh)
const GLib = imports.gi.GLib;
const here = GLib.path_get_dirname(GLib.canonicalize_filename(imports.system.programPath, GLib.get_current_dir()));
const read = path => new TextDecoder().decode(GLib.file_get_contents(path)[1]);

// A QML ".pragma library" file is plain JS once the pragma is gone
const Swipe = new Function(read(here + "/../core/Swipe.js").replace(".pragma library", "")
    + "; return { perMm, parse, fresh, feed, skips };")();

let count = 0, failures = 0;
function eq(what, got, expected) {
    count++;
    if (JSON.stringify(got) !== JSON.stringify(expected)) {
        failures++;
        print("✗ " + what + "\n    expected: " + JSON.stringify(expected) + "\n    got:      " + JSON.stringify(got));
    }
}

// Every line of a recording through the swipe: how it ended, and the furthest it showed in mm
// (a millimetre or so under the path: libinput and the lock each keep the very start)
function replay(name, reachMm) {
    const s = Swipe.fresh();
    let end = "", far = 0;
    for (const line of read(here + "/fixtures/" + name + ".txt").split("\n")) {
        const ev = Swipe.parse(line);
        if (!ev)
            continue;
        end = Swipe.feed(s, ev, reachMm * Swipe.perMm);
        far = Math.max(far, Math.abs(s.x));
    }
    return [end, Math.round(far / Swipe.perMm)];
}

// --- the lines ---------------------------------------------------------------------
eq("parse: a first line", Swipe.parse(" event15  POINTER_SCROLL_FINGER        +0.026s\tvert 0.00/0.0 horiz 8.94/0.0* (finger)"),
   { t: 0.026, dx: 8.94, dy: 0, stop: false });
eq("parse: a repeated line carries a count", Swipe.parse(" event15  POINTER_SCROLL_FINGER     2  +0.034s\tvert -5.26/0.0* horiz -8.41/0.0* (finger)"),
   { t: 0.034, dx: -8.41, dy: -5.26, stop: false });
eq("parse: both axes at 0 is the fingers leaving", Swipe.parse(" event15  POINTER_SCROLL_FINGER    41  +0.362s\tvert 0.00/0.0* horiz 0.00/0.0* (finger)").stop, true);
eq("parse: other lines are not for us", [
    "-event4   DEVICE_ADDED                 PIXA3854:00 093A:1343 Touchpad    seat0 default group1  cap:pg  size 118x72mm tap (dl off) left",
    " event15  GESTURE_SWIPE_UPDATE      2  +3.426s\t4  7.36/ 0.00 ( 7.36/ 0.00 unaccelerated)",
    " event8   POINTER_SCROLL_WHEEL         +1.000s\tvert 15.00/120.0* horiz 0.00/0.0 (wheel)",
    ""].map(Swipe.parse), [null, null, null, null]);

// --- the recordings, at the default 30 mm ------------------------------------------
eq("35 mm to the right goes back", replay("right", 30), ["back", 34]);
eq("35 mm to the left goes forward", replay("left", 30), ["forward", 34]);
eq("a scroll down is a scroll", replay("vertical", 30), ["none", 0]);
eq("12 mm is too short", replay("short", 30), ["none", 10]);
eq("a 22 mm flick makes it on its speed", replay("flick", 30), ["back", 18]);
eq("... but not past a longer reach", replay("flick", 45)[0], "none");
eq("35 mm out and 30 back does nothing", replay("turnback", 30), ["none", 34]);
eq("a scroll that turns sideways stays a scroll", replay("down-then-right", 30), ["none", 0]);
eq("35 mm, a rest, then up: back", replay("held", 30), ["back", 34]);
eq("27 mm and a rest: the speed is gone with the rest", replay("held-short", 30), ["none", 26]);
eq("the same 27 mm is enough for a 25 mm reach", replay("held-short", 25)[0], "back");
eq("a slanted swipe is still sideways", replay("slant", 30), ["back", 34]);

// --- the state ---------------------------------------------------------------------
const s = Swipe.fresh();
replay("right", 30);
Swipe.feed(s, { t: 1, dx: 20, dy: 0, stop: false }, 300);
Swipe.feed(s, { t: 1.01, dx: 0, dy: 0, stop: true }, 300);
eq("fresh again once the fingers left", s, Swipe.fresh());
eq("fingers up with nothing before", Swipe.feed(Swipe.fresh(), { t: 2, dx: 0, dy: 0, stop: true }, 300), "none");

// --- apps left alone ---------------------------------------------------------------
eq("skips: a part of the app id, any case", [Swipe.skips("LibreWolf", "librewolf"), Swipe.skips("io.gitlab.librewolf-community", "gimp, librewolf")], [true, true]);
eq("skips: others, an empty list, no window", [Swipe.skips("kitty", "librewolf"), Swipe.skips("kitty", " , "), Swipe.skips("", "librewolf")], [false, false, false]);

print(failures ? failures + "/" + count + " failed" : count + " tests passed");
imports.system.exit(failures ? 1 : 0);
