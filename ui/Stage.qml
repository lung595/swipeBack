import QtQuick
import qs.Common
import "Styles.js" as Styles

// One bubble style, loaded and driven. The swipe comes from `gesture`, the look from the
// plugin's saved settings (the keys of components/settings/Sections.js and the style's own
// knobs). The daemon's window (Edge.qml) and the settings' preview each hold one, so a style
// is given the same things in both.
Loader {
    id: stage

    // Who tells the swipe: any object with t, live, fromRight, forward, outcome, armed and
    // drift, as SwipeBack.qml has them
    property var gesture: null
    // The plugin's settings as saved, { key: value }
    property var pluginData: ({})

    readonly property bool live: gesture?.live ?? false
    readonly property bool fromRight: gesture?.fromRight ?? false

    readonly property string style: Styles.style(pluginData.bubbleStyle ?? "expressive").id
    readonly property real sizeScale: ({
            small: 0.8,
            large: 1.3
        })[pluginData.bubbleSize] ?? 1
    readonly property string colour: pluginData.bubbleColor ?? "accent"
    readonly property string custom: pluginData.bubbleCustomColor ?? ""
    // A custom colour not picked yet, or not one, is the accent
    readonly property bool own: colour === "custom" && /^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$/.test(custom)
    readonly property color tint: own ? custom : colour === "neutral" ? Theme.surfaceText : Theme.primary
    readonly property color onTint: own ? (Theme.isLightColor(tint) ? Theme.contrastDark : Theme.contrastLight) : colour === "neutral" ? Theme.surfaceContainerHighest : Theme.primaryText
    readonly property real stroke: Math.max(50, Math.min(250, Number(pluginData.bubbleStroke ?? 100) || 100)) / 100
    readonly property real fillOpacity: Math.max(20, Math.min(100, Number(pluginData.bubbleOpacity ?? 100) || 100)) / 100
    // Only where the compositor blurs and the shell has blur turned on
    readonly property bool blur: (pluginData.bubbleBlur ?? false) && Theme.blurLayersActive
    readonly property bool reduceMotion: pluginData.reduceMotion ?? false
    readonly property var tweaks: Styles.tweaks(style, pluginData)

    // What the style gives back: something of it shows, the room it asks for at its edge
    // (no height: the whole edge), and the round rectangle to blur behind (no width: none)
    readonly property bool shown: live || Number(item?.shown ?? 0) > 0.01
    readonly property real stageWidth: item?.stageWidth ?? 1
    readonly property real stageHeight: item?.stageHeight ?? 0
    // The knobs the style draws itself, of "fillOpacity" and "blur". The others are done here,
    // plainly, so each works in every style: all of it fades as one, and the blur is behind
    // all it draws (what its children span, within its room).
    readonly property var handles: item?.handles ?? []
    property rect around: Qt.rect(0, 0, 0, 0)
    readonly property rect blurRect: !blur || !item ? Qt.rect(0, 0, 0, 0) : handles.includes("blur") ? item.blurRect : around
    readonly property real blurRadius: handles.includes("blur") ? item?.blurRadius ?? 0 : Math.min(around.width, around.height) / 2

    // Not a binding: an item works out what its children span as it is first asked, and says
    // so at once, which a binding takes for a loop
    function span() {
        if (!item)
            return;
        const c = item.childrenRect, x = Math.max(0, c.x), y = Math.max(0, c.y);
        around = Qt.rect(x, y, Math.max(0, Math.min(width, c.x + c.width) - x), Math.max(0, Math.min(height, c.y + c.height) - y));
    }

    onWidthChanged: span()
    onHeightChanged: span()

    Connections {
        target: stage.item

        function onChildrenRectChanged() {
            stage.span();
        }
    }

    opacity: handles.includes("fillOpacity") ? 1 : fillOpacity
    // As one picture, or its parts would show through each other
    layer.enabled: opacity < 1

    source: Qt.resolvedUrl(Styles.style(style).file)
    // live last, so the others are in when a style sees the fingers leave
    onLoaded: {
        const inputs = {
            t: () => stage.gesture?.t ?? 0,
            armed: () => stage.gesture?.armed ?? false,
            fromRight: () => stage.fromRight,
            forward: () => stage.gesture?.forward ?? false,
            outcome: () => stage.gesture?.outcome ?? "",
            drift: () => stage.gesture?.drift ?? 0,
            sizeScale: () => stage.sizeScale,
            tint: () => stage.tint,
            onTint: () => stage.onTint,
            stroke: () => stage.stroke,
            fillOpacity: () => stage.fillOpacity,
            blur: () => stage.blur,
            reduceMotion: () => stage.reduceMotion,
            tweaks: () => stage.tweaks,
            live: () => stage.live
        };
        for (const key in inputs)
            item[key] = Qt.binding(inputs[key]);
        span();
    }
}
