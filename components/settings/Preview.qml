import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.Common
import qs.Services
import "../../ui"

// The bubble as the settings make it, over the wallpaper: it plays a swipe by itself (one that
// acts, one let go short, then the same the other way), and follows the fingers whenever two
// are on the touchpad. While it is on screen in the focused window the daemon only rehearses
// (SwipeBack.qml's rehearser), so trying a swipe here goes back nowhere.
ClippingRectangle {
    id: preview

    readonly property var daemon: PluginService.pluginDaemonInstances?.swipeBack ?? null
    readonly property var saved: SettingsData.pluginSettings?.swipeBack ?? ({})
    // The page's flickable, found once the page is in it
    property Item scroller: null
    // The knobs it shows the effect of: it stays in sight for as long as they scroll by
    property Item within: null
    // On screen: shown, in a shown window, within what the flickable shows of the page
    readonly property bool shownHere: visible && (Window.window?.visible ?? false) && (!scroller || (y => y + height > 0 && y < scroller.height)(mapToItem(scroller.contentItem, 0, 0).y - scroller.contentY))
    // What the daemon rehearses for: a window left open behind another must not eat the swipes
    readonly property bool watched: shownHere && (Window.active ?? false)
    // The script plays; false while the fingers have it, and a moment after they left
    property bool own: true
    // 0 back that acts, 1 back let go short, 2 and 3 the same going forward
    property int turn: 0
    // The script's clock, 0 to 1 as its fingers go
    property real u: 0

    function find() {
        let f = parent;
        while (f && f.contentY === undefined)
            f = f.parent;
        scroller = f;
        if (daemon)
            daemon.rehearser = preview;
    }

    function begin() {
        const invert = saved.invert ?? false;
        // A forward that is turned off shows no bubble: those turns are left out
        if ((turn >= 2) !== invert && !(saved.forward ?? true))
            turn = (turn + 2) % 4;
        play.fromRight = turn >= 2;
        play.forward = play.fromRight !== invert;
        u = 0;
        play.live = true;
        play.outcome = "";
    }

    // The daemon's own order: the fingers leave, then how it ended is told. Cut short (the
    // box left the screen, or real fingers came), it ends as a swipe let go.
    function end(cut) {
        const acted = !cut && turn % 2 === 0;
        play.live = false;
        u = 0;
        play.outcome = !acted ? "none" : play.forward ? "forward" : "back";
        turn = (turn + 1) % 4;
    }

    y: scroller && within ? Math.max(0, Math.min(within.height - parent.y - height, scroller.contentY - parent.mapToItem(scroller.contentItem, 0, 0).y)) : 0
    width: parent.width
    height: 220
    radius: Theme.cornerRadius
    color: Theme.wallpaperPath.startsWith("#") ? Theme.wallpaperPath : Theme.surfaceContainer

    Component.onCompleted: Qt.callLater(find)
    onDaemonChanged: find()

    // What a style is told of the swipe, as SwipeBack.qml tells it
    QtObject {
        id: play

        property bool live: false
        property bool fromRight: false
        property bool forward: false
        property string outcome: ""
        readonly property real t: live ? preview.u * (preview.turn % 2 === 0 ? 1.15 : 0.7) : 0
        readonly property bool armed: live && t >= 1
        readonly property real drift: 0
    }

    SequentialAnimation {
        loops: Animation.Infinite
        running: preview.shownHere && preview.own
        onRunningChanged: if (!running && play.live)
            preview.end(true)

        ScriptAction {
            script: preview.begin()
        }
        NumberAnimation {
            target: preview
            property: "u"
            from: 0
            to: 1
            duration: 1100
            easing.type: Easing.InOutSine
        }
        PauseAnimation {
            duration: 600
        }
        ScriptAction {
            script: preview.end()
        }
        PauseAnimation {
            duration: 1700
        }
    }

    Connections {
        target: preview.daemon

        function onLiveChanged() {
            if (preview.daemon.live) {
                handBack.stop();
                preview.own = false;
            } else {
                handBack.restart();
            }
        }
    }

    // The bubble has left by then; the script takes over at rest, the end told as the daemon has it
    Timer {
        id: handBack

        interval: 1800
        onTriggered: {
            play.outcome = preview.daemon?.outcome ?? "";
            preview.own = true;
        }
    }

    Image {
        id: backdrop

        anchors.fill: parent
        visible: status === Image.Ready
        source: Theme.wallpaperPath.startsWith("/") ? "file://" + Theme.wallpaperPath : ""
        sourceSize.width: 960
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    // The compositor's blur is behind the shell's windows, not in them: here it is imitated
    Item {
        id: patch

        anchors.fill: parent
        visible: false
        layer.enabled: true

        Rectangle {
            x: edge.x + stage.blurRect.x
            y: edge.y + stage.blurRect.y
            width: stage.blurRect.width
            height: stage.blurRect.height
            radius: stage.blurRadius
        }
    }

    MultiEffect {
        anchors.fill: parent
        visible: backdrop.visible && stage.blurRect.width > 0
        source: backdrop
        blurEnabled: true
        blur: 1
        blurMax: 48
        maskEnabled: true
        maskSource: patch
    }

    // The daemon's window at its edge of the screen (ui/Edge.qml), here at the box's
    Item {
        id: edge

        x: stage.fromRight ? parent.width - width : 0
        y: (parent.height - height) / 2
        width: stage.stageWidth
        height: stage.stageHeight > 0 ? stage.stageHeight : parent.height

        Stage {
            id: stage

            anchors.fill: parent
            gesture: preview.own || !preview.daemon ? play : preview.daemon
            pluginData: preview.saved
        }
    }
}
