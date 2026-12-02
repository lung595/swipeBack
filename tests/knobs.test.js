// The styles' contract: every ui/<id>/Knobs.js entry is well made, ui/Styles.js gathers them,
// and every ui/<id>/SwipeBubble.qml still has what ui/Stage.qml binds and reads.
// Run with: gjs tests/knobs.test.js [style id] (or sh tests/run.sh); with an id, only that
// style's own files are checked, so one style's work never waits on another's.
imports.searchPath.unshift(imports.gi.GLib.path_get_dirname(imports.system.programPath));
const { load, read: file, listFiles, eq, done } = imports.harness;

const ids = ["expressive", "sling", "critter", "indicator", "drop", "comet"];
const only = ARGV[0] || "";
if (only && !ids.includes(only)) {
    print("no such style: " + only + " (" + ids.join(", ") + ")");
    imports.system.exit(2);
}

const whole = n => typeof n === "number" && Number.isInteger(n);
const text = s => typeof s === "string" && s.trim() !== "";

// What is wrong with one knob, [] when nothing is
function faults(k) {
    const out = [];
    if (!k || typeof k !== "object")
        return ["not an object"];
    if (!/^[a-z][A-Za-z0-9]*$/.test(k.key || ""))
        out.push("key is not camelCase letters and digits");
    for (const f of ["label", "help"]) {
        if (!text(k[f]))
            out.push(f + " is empty");
    }
    if (!Array.isArray(k.words) || k.words.length === 0 || !k.words.every(text))
        out.push("words must be a filled list of texts");
    if (k.kind === "slider") {
        if (![k.min, k.max, k.step, k.default].every(whole))
            out.push("min, max, step and default must be whole numbers");
        else if (k.step < 1 || k.max <= k.min || (k.max - k.min) % k.step !== 0)
            out.push("max must be a whole number of steps above min");
        else if (k.default < k.min || k.default > k.max || (k.default - k.min) % k.step !== 0)
            out.push("default is not a step within min and max");
        if (k.unit !== undefined && typeof k.unit !== "string")
            out.push("unit must be a text");
    } else if (k.kind === "toggle") {
        if (typeof k.default !== "boolean")
            out.push("default must be true or false");
    } else if (k.kind === "choice") {
        const o = Array.isArray(k.options) ? k.options : [];
        if (o.length < 2 || !o.every(x => x && text(x.value) && text(x.label)))
            out.push("options must be two or more { value, label }");
        else if (new Set(o.map(x => x.value)).size !== o.length)
            out.push("an option value is there twice");
        else if (!o.some(x => x.value === k.default))
            out.push("default is not one of the options");
    } else {
        out.push("kind must be slider, toggle or choice");
    }
    return out;
}

// The checker itself, on knobs made for it (the styles' lists may be empty)
const slider = { key: "tension", label: "Tension", help: "How hard the elastic pulls back", words: ["spring", "ressort"], kind: "slider", min: 20, max: 100, step: 5, unit: "%", default: 60 };
const toggle = { key: "sparks", label: "Sparks", help: "A few sparks trail behind", words: ["étincelles"], kind: "toggle", default: true };
const choice = { key: "shape", label: "Shape", help: "What the bubble turns into", words: ["forme"], kind: "choice", options: [{ value: "cookie", label: "Cookie" }, { value: "flower", label: "Flower" }], default: "cookie" };
eq([slider, toggle, choice].map(faults), [[], [], []], "a good slider, toggle and choice");
eq(faults({ ...slider, default: 62 }), ["default is not a step within min and max"], "a default off its steps");
eq(faults({ ...slider, default: 120 }), ["default is not a step within min and max"], "a default out of range");
eq(faults({ ...slider, max: 98 }), ["max must be a whole number of steps above min"], "a range that is no whole number of steps");
eq(faults({ ...slider, min: 0.5 }), ["min, max, step and default must be whole numbers"], "a fraction");
eq(faults({ ...toggle, default: 1 }), ["default must be true or false"], "a toggle that is not a boolean");
eq(faults({ ...choice, default: "star" }), ["default is not one of the options"], "a default that is no option");
eq(faults({ ...choice, options: [choice.options[0]] }), ["options must be two or more { value, label }"], "a choice of one");
eq(faults({ ...slider, key: "sling_tension", words: [], kind: "dial" }), ["key is not camelCase letters and digits", "words must be a filled list of texts", "kind must be slider, toggle or choice"], "a bad key, no words, an unknown kind");

// Each style's own file, read alone: one that does not parse fails here and nowhere else
const inputs = ["real t", "bool live", "bool fromRight", "bool forward", "string outcome", "real sizeScale", "color tint", "color onTint", "real stroke", "real fillOpacity", "bool blur", "var tweaks", "bool reduceMotion", "real drift", "bool armed"];
const outputs = ["shown", "stageWidth", "stageHeight", "handles", "blurRect", "blurRadius"];
for (const id of only ? [only] : ids) {
    let knobs = null;
    try {
        knobs = load("ui/" + id + "/Knobs.js").KNOBS;
    } catch (e) {
        eq(String(e), "", "ui/" + id + "/Knobs.js parses");
        continue;
    }
    eq(Array.isArray(knobs) && knobs.length <= 5, true, id + ": KNOBS is a list of five at most");
    for (const k of knobs)
        eq(faults(k), [], id + ": knob " + (k && k.key));
    const keys = knobs.map(k => k.key);
    eq(new Set(keys).size, keys.length, id + ": no knob key twice");
    const qml = file("ui/" + id + "/SwipeBubble.qml");
    eq(inputs.filter(i => !new RegExp("\\n    property " + i + ":").test(qml)), [], id + ": every input is declared");
    eq(outputs.filter(o => !new RegExp("\\n    (readonly )?property \\w+ " + o + ":").test(qml)), [], id + ": every output is declared");
    const drawn = listFiles("ui/" + id, p => p.endsWith(".qml"), () => false).map(file).join("\n");
    eq(keys.filter(k => !drawn.includes("tweaks." + k)), [], id + ": every knob is read as tweaks.<key> in the style's files");
    // What a style says it draws itself must be a knob ui/Stage.qml would else do for it
    const handles = (qml.match(/\n    readonly property var handles: \[([^\]]*)\]/) || ["", "?"])[1].split(",").map(h => h.trim()).filter(h => h !== "");
    eq(handles.filter(h => h !== '"fillOpacity"' && h !== '"blur"'), [], id + ": handles names fillOpacity and blur alone");
    if (handles.includes('"blur"'))
        eq(/readonly property rect blurRect: Qt\.rect\(0, 0, 0, 0\)\n/.test(qml), false, id + ": a style that handles blur gives a blurRect");
}
if (only)
    done();

// The gathering: Styles.js hands out each style's list, saved under keys no setting has
const St = load("ui/Styles.js");
const S = load("components/settings/Sections.js");
eq(St.STYLES.map(s => s.id), ids, "the styles this test knows are the ones there are");
for (const id of ids)
    eq(St.knobs(id), load("ui/" + id + "/Knobs.js").KNOBS, id + ": Styles.js gathers its knobs");
eq(St.knobs("nope"), [], "an unknown style has none");
const saved = St.knobSettings().map(k => k.key);
eq(new Set(saved).size, saved.length, "no saved knob key twice");
eq(S.SETTINGS.filter(s => s.key.includes("_")).map(s => s.key), [], "no setting of the page has a _ in its key, so no knob's key is one");
eq(St.knobSettings().filter(k => k.section !== "appearance" || k.anchor !== "bubbleStyle").map(k => k.key), [], "a knob is searched in Appearance, and lands on the cards when hidden");
eq(S.searchable().length, S.SETTINGS.length + saved.length, "the search has the table and every knob");

// tweaks: every knob there, a saved value kept only if the knob can take it
for (const id of ids) {
    const defaults = {};
    for (const k of St.knobs(id))
        defaults[k.key] = k.default;
    eq(St.tweaks(id, {}), defaults, id + ": nothing saved gives the defaults");
    eq(St.tweaks(id, null), defaults, id + ": no data gives the defaults");
}
eq(St.knobKey("sling", "tension"), "sling_tension", "where a knob is saved");
eq([St.valid(slider, 80), St.valid(slider, 500), St.valid(slider, -3), St.valid(slider, "80"), St.valid(slider, NaN), St.valid(slider, undefined)], [80, 100, 20, 60, 60, 60], "a slider keeps a number within its range");
eq([St.valid(toggle, false), St.valid(toggle, 0), St.valid(toggle, undefined)], [false, true, true], "a toggle keeps a boolean");
eq([St.valid(choice, "flower"), St.valid(choice, "star"), St.valid(choice, undefined)], ["flower", "cookie", "cookie"], "a choice keeps one of its options");

// Stage.qml gives a style every input, live last
const stage = file("ui/Stage.qml");
const bound = [...stage.slice(stage.indexOf("const inputs = {"), stage.indexOf("};", stage.indexOf("const inputs = {"))).matchAll(/\n\s+(\w+): \(\) =>/g)].map(m => m[1]);
eq(bound.slice().sort(), inputs.map(i => i.split(" ")[1]).sort(), "ui/Stage.qml binds every input, and only those");
eq(bound[bound.length - 1], "live", "live is bound last");
eq(["fillOpacity", "blur"].filter(k => !stage.includes('handles.includes("' + k + '")')), [], "ui/Stage.qml does plainly what a style does not handle");
done();
