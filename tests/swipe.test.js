// core/Swipe.js on what `libinput debug-events` really printed (tests/fixtures, recorded on
// libinput 1.32 from a scripted virtual touchpad, diagonal.txt and quick.txt from real fingers: the file name
// tells the fingers' path).
// Run: gjs tests/swipe.test.js (or sh tests/run.sh)
const GLib = imports.gi.GLib;
const here = GLib.path_get_dirname(GLib.canonicalize_filename(imports.system.programPath, GLib.get_current_dir()));
const read = path => new TextDecoder().decode(GLib.file_get_contents(path)[1]);

// A QML ".pragma library" file is plain JS once the pragma is gone
const Swipe = new Function(read(here + "/../core/Swipe.js").replace(".pragma library", "")
    + "; return { perMm, parse, fresh, feed, skips, allows, act, fromEdge, touch };")();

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
function replay(name, reachMm, tune) {
    const s = Swipe.fresh();
    let end = "", far = 0;
    for (const line of read(here + "/fixtures/" + name + ".txt").split("\n")) {
        const ev = Swipe.parse(line);
        if (!ev)
            continue;
        end = Swipe.feed(s, ev, reachMm * Swipe.perMm, tune);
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
eq("... but not at the longest reach, that wants 300 mm/s", replay("flick", 60)[0], "none");
eq("a quick 24 mm swipe goes, however slow its last event (real fingers)", replay("quick", 30), ["forward", 24]);
eq("35 mm out and 30 back does nothing", replay("turnback", 30), ["none", 34]);
eq("a scroll that turns sideways stays a scroll", replay("down-then-right", 30), ["none", 0]);
eq("35 mm, a rest, then up: back", replay("held", 30), ["back", 34]);
eq("27 mm and a rest: the speed is gone with the rest", replay("held-short", 30), ["none", 26]);
eq("the same 27 mm is enough for a 25 mm reach", replay("held-short", 25)[0], "back");
eq("a slanted swipe is still sideways", replay("slant", 30), ["back", 34]);
eq("a stroke 34° off level, scrolling a list, stays a scroll (real fingers)", replay("diagonal", 30), ["none", 0]);

// --- the gesture settings ----------------------------------------------------------
eq("angle loose: the same 34° stroke is a swipe", replay("diagonal", 30, { angle: "loose" })[0], "back");
eq("angle strict: a level swipe still goes", replay("slant", 30, { angle: "strict" })[0], "back");
eq("flick off: the 18 mm flick and the quick 24 mm swipe do nothing", [replay("flick", 30, { flick: "off" })[0], replay("quick", 30, { flick: "off" })[0]], ["none", "none"]);
eq("flick off: the full reach still goes", replay("right", 30, { flick: "off" })[0], "back");
eq("flick strong: the 18 mm flick makes it past a 60 mm reach", replay("flick", 60, { flick: "strong" })[0], "back");
eq("flick strong: a slow 10 mm stays nothing", replay("short", 30, { flick: "strong" })[0], "none");
eq("an unknown setting value is normal", replay("diagonal", 30, { angle: "wild", flick: "wild" })[0], "none");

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

eq("fromEdge: right from the left fifth, left from the right fifth, anywhere when unknown", [Swipe.fromEdge(0.1, 1), Swipe.fromEdge(0.5, 1), Swipe.fromEdge(0.9, 1), Swipe.fromEdge(0.9, -1), Swipe.fromEdge(0.1, -1), Swipe.fromEdge(0.2, 1), Swipe.fromEdge(0.8, -1), Swipe.fromEdge(NaN, 1), Swipe.fromEdge(undefined, -1), Swipe.fromEdge(0.1, 0)], [true, false, false, true, false, true, true, true, true, false]);
eq("allows: all but the excluded, no app (desktop, shell menu) only where a plugin takes the side buttons", [Swipe.allows("kitty", "all", "librewolf", ""), Swipe.allows("librewolf", "all", "librewolf", "kitty"), Swipe.allows("", "all", "", ""), Swipe.allows("", "all", "", "", true), Swipe.allows("", "only", "", "kitty", true)], [true, false, false, true, false]);
eq("allows: only the listed, never a shell panel", [Swipe.allows("kitty", "only", "", "kitty"), Swipe.allows("foot", "only", "", "kitty"), Swipe.allows("", "only", "", "kitty")], [true, false, false]);

// Every mode ("wild": an unknown one, read as "all") with shell true, false and left out, kitty
// listed in only and librewolf excluded. With no app it goes only when shell is true, never in "only";
// a focused app does not care about shell, so an excluded one stays excluded
const modes = ["all", "only", "wild"];
const grid = appId => modes.map(mode => [true, false, undefined].map(shell => Swipe.allows(appId, mode, "librewolf", "kitty", shell)));
eq("allows grid: no app", grid(""), [[true, false, false], [false, false, false], [true, false, false]]);
eq("allows grid: kitty, listed and not excluded", grid("kitty"), [[true, true, true], [true, true, true], [true, true, true]]);
eq("allows grid: librewolf, excluded and not listed", grid("librewolf"), [[false, false, false], [false, false, false], [false, false, false]]);

// SwipeBack.qml: shellTakes from every plugin daemon's takesSideButtons, and paused hands it to
// allows(). Each expression is taken from the file as written and run on stand-ins.
const daemon = read(here + "/../SwipeBack.qml");
const expr = name => (daemon.match(new RegExp("readonly property bool " + name + ": (.+)")) ?? [])[1] ?? "false";
const shellTakes = new Function("PluginService", "return " + expr("shellTakes"));
eq("shellTakes: true when one daemon takes the side buttons", shellTakes({ pluginDaemonInstances: { swipeBack: {}, shelf: { takesSideButtons: true } } }), true);
eq("shellTakes: false when none does, or not as a true bool", [{ shelf: { takesSideButtons: false } }, { shelf: { takesSideButtons: "yes" } }, { shelf: null, other: {} }, {}, undefined].map(d => shellTakes({ pluginDaemonInstances: d })), [false, false, false, false, false]);
const paused = new Function("active", "pauseFullscreen", "win", "appMode", "excluded", "onlyApps", "shellTakes", "Swipe", "return " + expr("paused"));
eq("paused: no focused app goes on only while a daemon takes the side buttons", [paused(true, true, null, "all", "", "", true, Swipe), paused(true, true, null, "all", "", "", false, Swipe), paused(true, true, null, "only", "", "kitty", true, Swipe)], [false, true, true]);
eq("paused: shellTakes leaves a focused app as it was", [paused(true, true, { appId: "librewolf" }, "all", "librewolf", "", true, Swipe), paused(true, true, { appId: "kitty" }, "all", "librewolf", "", false, Swipe)], [true, false]);

// --- one finger from a screen edge ------------------------------------------------
// A drag of `mm` along (dx, dy) in 2 mm steps 16 ms apart, then the lift, through touch()
function drag(side, dx, dy, mm, reachMm, pause) {
    const s = Swipe.fresh(), n = Math.round(mm / 2);
    let end = "", t = 0;
    for (let i = 0; i < n; i++) {
        t += 0.016;
        end = Swipe.touch(s, { t: t, dx: dx * 2 * Swipe.perMm, dy: dy * 2 * Swipe.perMm, stop: false }, reachMm * Swipe.perMm, null, side);
    }
    return [end, Swipe.touch(s, { t: t + (pause || 0.016), dx: 0, dy: 0, stop: true }, reachMm * Swipe.perMm, null, side)];
}
eq("touch: from the left edge inward goes back", drag(-1, 1, 0, 40, 30), ["", "back"]);
eq("touch: from the right edge inward goes back too", drag(1, -1, 0, 40, 30), ["", "back"]);
eq("touch: outward from either edge does nothing", [drag(-1, -1, 0, 40, 30)[1], drag(1, 1, 0, 40, 30)[1]], ["none", "none"]);
eq("touch: along the edge is a scroll", drag(-1, 0.3, 1, 40, 30)[1], "none");
eq("touch: short and slow does nothing", drag(-1, 1, 0, 10, 30, 0.3)[1], "none");
// Real fingers, logged at 5.1 px/mm: the first step (1, 1) px is no slant, and 27° from level still goes
function steps(side, pts, perMm) {
    const s = Swipe.fresh(), u = Swipe.perMm / perMm;
    let end = "";
    for (let i = 1; i < pts.length; i++)
        end = Swipe.touch(s, { t: i * 0.012, dx: (pts[i][0] - pts[i - 1][0]) * u, dy: (pts[i][1] - pts[i - 1][1]) * u, stop: false }, 12 * Swipe.perMm, null, side);
    return [end, Swipe.touch(s, { t: pts.length * 0.012, dx: 0, dy: 0, stop: true }, 12 * Swipe.perMm, null, side)];
}
eq("touch: a 1 px slant first, then level", steps(-1, [[0, 287], [1, 288], [3, 288], [7, 290], [13, 291], [20, 294], [33, 299], [51, 307], [80, 320], [112, 331], [141, 342], [161, 346]], 5.1)[1], "back");
eq("touch: 27° from level", steps(-1, [[3, 408], [4, 409], [5, 409], [7, 410], [10, 412], [14, 415], [22, 419], [41, 427], [64, 436], [83, 445], [102, 458], [120, 470]], 5.1)[1], "back");
eq("touch: straight down the edge stays a scroll", steps(-1, [[0, 100], [1, 110], [2, 130], [3, 160], [4, 200], [5, 260]], 5.1)[1], "none");
eq("touch: short and quick is a flick", drag(-1, 2, 0, 6, 30)[1], "back");

// --- what an end stands for --------------------------------------------------------
eq("act: as is", [Swipe.act("back", false, true), Swipe.act("forward", false, true)], ["back", "forward"]);
eq("act: inverted", [Swipe.act("back", true, true), Swipe.act("forward", true, true)], ["forward", "back"]);
eq("act: forward off drops forward only", [Swipe.act("forward", false, false), Swipe.act("back", true, false), Swipe.act("forward", true, false)], ["none", "none", "back"]);
eq("act: nothing stays nothing", [Swipe.act("", true, true), Swipe.act("none", true, true)], ["", "none"]);

print(failures ? failures + "/" + count + " failed" : count + " tests passed");
imports.system.exit(failures ? 1 : 0);
