import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Common
import qs.Services
import qs.Modules.Plugins
import "core/Swipe.js" as Swipe
import "ui"

// Two fingers across the touchpad go back or forward everywhere, Firefox's way: right is
// back, left forward, with a bubble at the screen's edge (ui/Edge.qml, the styles of ui/Styles.js).
//
// The compositor has no such gesture and gives two-finger travel to the app as a scroll, so
// this reads the touchpad beside it: `libinput debug-events` (needs read access to the
// touchpad's event node, a udev uaccess rule the settings page spells out), whose finger
// scroll core/Swipe.js tells a swipe from. A swipe ends as one click of a virtual mouse's
// back or forward button (scripts/inject.py), which goes to what is under the pointer.
// The scroll itself still reaches the app: nothing here can take it away.
//
// One finger from the touchscreen's left or right edge goes back too, Android's way: an
// invisible strip at each edge (ui/TouchStrip.qml) takes the touch, so the app never sees it,
// and the click goes where the finger let go (the pointer is put there first).
PluginComponent {
    id: root

    // The settings, keys and defaults as SwipeBackSettings.qml shows them
    readonly property bool active: pluginData.active ?? true
    // The two ways in, each on or off
    readonly property bool touchpadOn: pluginData.touchpad ?? true
    readonly property bool touchscreenOn: pluginData.touchscreen ?? true
    readonly property bool pauseFullscreen: pluginData.pauseFullscreen ?? true
    // Browsers with a swipe of their own: one more would go back twice
    readonly property string excluded: pluginData.excluded ?? "firefox, librewolf, zen, floorp, waterfox"
    readonly property string appMode: pluginData.appMode ?? "all"
    readonly property string onlyApps: pluginData.onlyApps ?? ""
    readonly property bool invert: pluginData.invert ?? false
    readonly property bool forwardOn: pluginData.forward ?? true
    // Only a swipe that starts at the touchpad's left or right edge, toward its middle
    readonly property bool edgeOnly: pluginData.edgeOnly ?? false
    readonly property var tune: ({
            flick: pluginData.flick ?? "normal",
            angle: pluginData.angle ?? "normal"
        })
    readonly property bool keys: pluginData.action === "keys"
    // The bubble's own settings are read where it is drawn (ui/Stage.qml)
    readonly property bool indicator: pluginData.indicator ?? true
    // The travel that arms the bubble, in libinput's units
    readonly property real reach: Math.max(15, Math.min(60, Number(pluginData.reachMm ?? 30) || 30)) * Swipe.perMm
    // On the touchscreen, in millimetres of screen: 12 mm by default, a thumb's pull from the edge
    readonly property real touchReach: reach * Swipe.touchShare

    // The window with the keyboard, not the one under the pointer: Wayland tells no client
    // which that is. None while a panel of the shell has the keyboard.
    readonly property var win: ToplevelManager.activeToplevel
    // A plugin's shell surface, open now, that goes back and forward with the side buttons: its
    // daemon says so with `takesSideButtons` (Shelf in the Island)
    readonly property bool shellTakes: Object.values(PluginService.pluginDaemonInstances ?? {}).some(d => d?.takesSideButtons === true)
    readonly property bool paused: !active || pauseFullscreen && (win?.fullscreen ?? false) || !Swipe.allows(win?.appId ?? "", appMode, excluded, onlyApps, shellTakes)

    // The settings' preview while there is one (components/settings/Preview.qml sets it; gone
    // with the page). While it is watched the swipe is a rehearsal: read and told as ever,
    // for the preview to follow, but no button is pressed and no bubble shown at the edge.
    property Item rehearser: null
    readonly property bool rehearsal: rehearser?.watched ?? false

    // core/Swipe.js's state, and what the bubble shows of it
    property var swipe: Swipe.fresh()
    property real gone: 0
    // The way gone in reaches: what a style is given
    readonly property real t: Math.abs(gone) / (isNaN(atY) ? reach : touchReach)
    property bool live: false
    property bool fromRight: false
    property bool forward: false
    property string outcome: ""
    // A release now would act, quick flicks included: the styles' armed look
    property bool armed: false
    // The fingers' height on the touchpad as the swipe began (mm), and how far up (-) or down
    // (+) they wandered since, eased into -1..1: the bubble follows a little
    property real startY: NaN
    // Where across the touchpad the two fingers came down, 0 to 1 (scripts/fingers.py)
    property real startAt: NaN
    property real drift: 0
    // A one-finger swipe from a screen's edge: where on its screen it came down (logical px),
    // NaN for two fingers on the touchpad, the bubble's height then; and that screen
    property real atY: NaN
    property var touchScreen: null
    // The finger as it was last told: { x, y, y0, perMm }, null between swipes
    property var touchAt: null
    // Some touchscreen is plugged in (/proc/bus/input/devices, read once)
    property bool touchscreen: false
    readonly property bool strips: active && touchscreenOn && touchscreen && !paused && injector.running

    onLiveChanged: if (live)
        drift = 0

    // A touchpad could be read; the last swipe's end, how many acted, and the last ten swipes as
    // { mm, speed (mm/s), end } (`dms ipc call swipeBack status`, the settings' report)
    property bool touchpad: false
    // Its event node, for scripts/fingers.py
    property string pad: ""
    property string last: ""
    property int acted: 0
    property var recent: []

    function rest() {
        swipe = Swipe.fresh();
        live = false;
        gone = 0;
        touchAt = null;
    }

    // A swipe's end, either way in: kept for the status, and acted on unless "none". before:
    // what goes to the virtual mouse first (the pointer's place for a touch)
    function done(end, far, speed, before) {
        last = end;
        recent = recent.concat([{
                mm: Math.round(Math.abs(far) / Swipe.perMm),
                speed: Math.round(speed / Swipe.perMm),
                end: end
            }]).slice(-10);
        if (end !== "none" && injector.running) {
            injector.write(before + (keys ? "key " : "") + end + "\n");
            acted++;
        }
    }

    onPausedChanged: rest()
    onRehearsalChanged: {
        rest();
        sync();
    }

    function line(text) {
        if (text.indexOf("POINTER_SCROLL_FINGER") < 0) {
            // Only a touchpad has a tap setting
            if (text.indexOf("DEVICE_ADDED") >= 0 && /\stap[ (]/.test(text)) {
                touchpad = true;
                if (pad === "")
                    pad = /event\d+/.exec(text)?.[0] ?? "";
            }
            return;
        }
        const ev = Swipe.parse(text);
        if (!ev || paused && !rehearsal || !touchpadOn || touchAt !== null)
            return;
        const far = swipe.x, speed = ev.stop ? Swipe.speed(swipe, ev.t) : 0;
        const raw = Swipe.feed(swipe, ev, reach, tune);
        // Off the edge, with the edge-only swipe on: a scroll, the swipe shows and does nothing
        const away = edgeOnly && !Swipe.fromEdge(startAt, Math.sign(swipe.x || far));
        const end = Swipe.act(away && raw !== "" ? "none" : raw, invert, forwardOn);
        // What the fingers' way would do: no bubble for a forward that is turned off
        const goes = Swipe.act(swipe.x > 0 ? "back" : "forward", invert, true);
        // live first: the bubble keeps the way gone as the fingers left it
        live = !away && swipe.lock === 1 && swipe.x !== 0 && (forwardOn || goes === "back");
        if (live)
            atY = NaN;
        armed = live && Swipe.ready(swipe, ev.t, reach, tune);
        gone = swipe.x;
        if (gone !== 0) {
            fromRight = gone < 0;
            forward = goes === "forward";
        }
        if (live)
            outcome = "";
        if (end === "")
            return;
        outcome = end;
        if (!rehearsal)
            done(end, far, speed, "");
    }

    // One finger on a strip of ui/TouchStrip.qml: its phase, place on the strip's screen
    // (logical px) and time (s). The lock, reach and flick of two fingers, in millimetres of
    // screen; only inward counts, and both edges go back.
    function touch(strip, phase, x, y, t) {
        if (phase === "down") {
            rest();
            touchAt = { x: x, y: y, y0: y, perMm: strip.perMm };
            touchScreen = strip.screen;
            atY = y;
            return;
        }
        if (touchAt === null)
            return;
        if (phase === "cancel")
            return rest();
        const stop = phase === "up", u = Swipe.perMm / touchAt.perMm;
        const ev = { t: t, dx: stop ? 0 : (x - touchAt.x) * u, dy: stop ? 0 : (y - touchAt.y) * u, stop: stop };
        // A move of nothing would read as a scroll's first event
        if (!stop && ev.dx === 0 && ev.dy === 0)
            return;
        touchAt.x = x;
        touchAt.y = y;
        const far = swipe.x, speed = stop ? Swipe.speed(swipe, t) : 0;
        const end = Swipe.touch(swipe, ev, touchReach, tune, strip.side);
        live = swipe.lock === 1 && Math.sign(swipe.x) === -strip.side;
        armed = live && Swipe.ready(swipe, t, touchReach, tune);
        gone = swipe.x;
        if (gone !== 0) {
            fromRight = gone < 0;
            forward = false;
        }
        if (live) {
            outcome = "";
            // The bubble follows the finger a little, as it does two on the touchpad
            drift = Math.tanh((y - touchAt.y0) / touchAt.perMm / 12);
        }
        if (end === "")
            return;
        outcome = end;
        touchAt = null;
        done(end, far, speed, "at " + place(strip.screen, x, y) + "\n");
    }

    // A point of a screen as "<x> <y>", 0 to 1 across all the screens together: the room the
    // compositor maps the virtual mouse's absolute pointer to (niri's global bounding rectangle)
    function place(screen, x, y) {
        const all = Array.from(Quickshell.screens);
        const left = Math.min(...all.map(s => s.x)), top = Math.min(...all.map(s => s.y));
        const wide = Math.max(...all.map(s => s.x + s.width)) - left, tall = Math.max(...all.map(s => s.y + s.height)) - top;
        const at = (v, room) => Math.max(0, Math.min(1, v / room)).toFixed(5);
        return at(screen.x + x - left, wide) + " " + at(screen.y + y - top, tall);
    }

    // A line of scripts/fingers.py: "at <0..1>", "y <mm>" or "up"
    function finger(text) {
        // Kept past "up": the reader tells the lift before libinput ends the swipe, and the
        // next two fingers down tell their own "at" first
        if (text.startsWith("at ")) {
            startAt = Number(text.slice(3));
            return;
        }
        if (text === "up" || !live) {
            startY = text === "up" ? NaN : Number(text.slice(2));
            return;
        }
        const y = Number(text.slice(2));
        if (isNaN(startY))
            startY = y;
        // 12 mm of wander is most of the way; tanh keeps it from ever running off
        drift = Math.tanh((y - startY) / 12);
    }

    function sync() {
        reader.running = active && touchpadOn || rehearsal;
        injector.running = active;
    }

    onActiveChanged: sync()
    onTouchpadOnChanged: sync()

    // Starts both, and again if one died (a touchpad unplugged takes libinput with it)
    Timer {
        interval: 5000
        repeat: true
        triggeredOnStart: true
        running: root.active && !(reader.running === root.touchpadOn && injector.running) || root.rehearsal && !reader.running
        onTriggered: root.sync()
    }

    // shortcut: with no --device, libinput opens every input device this user may read and
    // says so for the others on stderr; fine while that is the touchpad alone. Name the
    // devices if the user ever joins the input group.
    Process {
        id: reader

        command: ["libinput", "debug-events"]
        stdout: SplitParser {
            onRead: text => root.line(text)
        }
        onRunningChanged: {
            root.rest();
            if (!running) {
                root.touchpad = false;
                root.pad = "";
            }
        }
    }

    // libinput keeps the sideways swipe level (dy 0), so the fingers' height comes from here
    Process {
        id: fingers

        command: ["python3", Paths.strip(Qt.resolvedUrl("scripts/fingers.py")), "/dev/input/" + root.pad]
        running: reader.running && root.pad !== ""
        stdout: SplitParser {
            onRead: text => root.finger(text)
        }
    }

    Process {
        id: injector

        command: ["python3", Paths.strip(Qt.resolvedUrl("scripts/inject.py"))]
        stdinEnabled: true
    }

    // shortcut: read once at start, a touchscreen plugged in later needs a shell restart; the
    // direct property (B: PROP bit 1, INPUT_PROP_DIRECT) also matches a pen display
    Process {
        running: true
        command: ["grep", "-qE", "^B: PROP=[0-9a-f]*[2367abef]$", "/proc/bus/input/devices"]
        onExited: code => root.touchscreen = code === 0
    }

    Variants {
        model: root.strips ? Quickshell.screens : []

        Scope {
            id: both

            required property var modelData

            TouchStrip {
                screen: both.modelData
                side: -1
                onTouched: (phase, x, y, t) => root.touch(this, phase, x, y, t)
            }

            TouchStrip {
                screen: both.modelData
                side: 1
                onTouched: (phase, x, y, t) => root.touch(this, phase, x, y, t)
            }
        }
    }

    Edge {
        id: edge

        screen: !isNaN(root.atY) && root.touchScreen ? root.touchScreen : CompositorService.getFocusedScreen()
        atY: root.atY
        gesture: root
        pluginData: root.pluginData
        on: root.indicator && !root.rehearsal

        WlrLayershell.namespace: "dms:swipeback"
    }

    IpcHandler {
        target: "swipeBack"

        function status(): string {
            return JSON.stringify({
                active: root.active,
                paused: root.paused,
                touchpad: root.touchpad,
                touchscreen: root.touchscreen,
                strips: root.strips,
                reading: reader.running,
                buttons: injector.running,
                focused: root.win?.appId ?? "",
                shell: root.shellTakes,
                at: isNaN(root.startAt) ? null : root.startAt,
                rehearsal: root.rehearsal,
                style: edge.stage.style,
                drawn: edge.stage.status === Loader.Ready,
                last: root.last,
                acted: root.acted,
                recent: root.recent
            });
        }
    }
}
