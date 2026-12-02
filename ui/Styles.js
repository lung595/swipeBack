.pragma library
.import "expressive/Knobs.js" as Expressive
.import "sling/Knobs.js" as Sling
.import "critter/Knobs.js" as Critter
.import "indicator/Knobs.js" as Indicator
.import "drop/Knobs.js" as Drop
.import "comet/Knobs.js" as Comet

// The bubble styles the settings offer, in their order: id (the bubbleStyle setting), the
// name and line of its card, and its file in ui/. Every style takes the inputs ui/Stage.qml
// binds (ui/expressive/SwipeBubble.qml says what each is) and gives shown, stageWidth,
// stageHeight (0: the whole height of its screen edge), handles, blurRect and blurRadius.
//
// A style's own knobs are the KNOBS of its ui/<id>/Knobs.js, 3 to 5 of them, each
//   { key, label, help, words[], kind, default, ... }
//   key      camelCase, unique in its style; saved in the plugin's data as "<id>_<key>"
//   label, help   the row's title and line in the settings
//   words    search synonyms, English and French, at least one
//   kind     "slider": min, max, step (whole numbers, max a whole number of steps from min),
//                      unit ("" or left out: none), default on a step
//            "toggle": default true or false
//            "choice": options [{ value, label, help? }], two or more, default one of the values
// The settings page draws them and the style reads them as tweaks.<key>, always filled.
var STYLES = [
    { "id": "expressive", "label": "Expressive", "file": "expressive/SwipeBubble.qml",
      "help": "A ring fills as you swipe, then turns into a cookie with a little pop" },
    { "id": "sling", "label": "Sling", "file": "sling/SwipeBubble.qml",
      "help": "The edge is an elastic you draw back; let go and it flings the bubble out" },
    { "id": "critter", "label": "Critter", "file": "critter/SwipeBubble.qml",
      "help": "A shy little shape peeks out, bristles, then hops free and rolls home" },
    { "id": "indicator", "label": "Indicator", "file": "indicator/SwipeBubble.qml",
      "help": "Shapes click round as you swipe while a wave fills the screen edge" },
    { "id": "drop", "label": "Drop", "file": "drop/SwipeBubble.qml",
      "help": "A drop of liquid pulled from the edge until its neck snaps" },
    { "id": "comet", "label": "Comet", "file": "comet/SwipeBubble.qml",
      "help": "An orb of light with a trail of sparks, and a burst when it goes" }
];

// The style of an id, the first one when the id is unknown (a style since removed)
function style(id) {
    return STYLES.find(s => s.id === id) ?? STYLES[0];
}

var OWN = { "expressive": Expressive.KNOBS, "sling": Sling.KNOBS, "critter": Critter.KNOBS,
            "indicator": Indicator.KNOBS, "drop": Drop.KNOBS, "comet": Comet.KNOBS };

// A style's own knobs, none when the id is unknown
function knobs(id) {
    return OWN[id] || [];
}

// The key a knob is saved under: no setting of the page has a "_" in its key, so none collides
function knobKey(id, key) {
    return id + "_" + key;
}

// A saved value if the knob can take it (a slider's kept within its range), else its default
function valid(knob, v) {
    if (knob.kind === "slider")
        return typeof v === "number" && isFinite(v) ? Math.max(knob.min, Math.min(knob.max, v)) : knob.default;
    if (knob.kind === "toggle")
        return typeof v === "boolean" ? v : knob.default;
    return knob.options.some(o => o.value === v) ? v : knob.default;
}

// A style's knob values out of the plugin's data, every knob of it there: { key: value }
function tweaks(id, data) {
    const out = {};
    for (const k of knobs(id))
        out[k.key] = valid(k, (data || {})[knobKey(id, k.key)]);
    return out;
}

// Every style's knobs as the settings search takes a setting (components/settings/Sections.js):
// a knob of a style that is not the chosen one lands on the style cards
function knobSettings() {
    const out = [];
    for (const s of STYLES) {
        for (const k of knobs(s.id))
            out.push({ "key": knobKey(s.id, k.key), "section": "appearance", "label": s.label + ": " + k.label,
                       "help": k.help, "words": k.words, "default": k.default, "anchor": "bubbleStyle" });
    }
    return out;
}
