// Search.js on swipeBack's table. Run with: gjs tests/settings-search.test.js (or sh tests/run.sh)
imports.searchPath.unshift(imports.gi.GLib.path_get_dirname(imports.system.programPath));
const { load, eq, done } = imports.harness;
const Se = load("components/settings/Search.js");
const Sec = load("components/settings/Sections.js");

const keys = q => Se.find(q).map(r => r.key);
const first = q => keys(q)[0];

// Every setting is found by its English name, a French synonym and one typo
const french = { active: "activer", touchpad: "pavé", touchscreen: "écran tactile", reachMm: "sensibilité", flick: "rapide", angle: "rigueur", edgeOnly: "bord", invert: "inverser", forward: "avant", appMode: "partout", excluded: "exclure", onlyApps: "inclure", pauseFullscreen: "plein écran", action: "clavier", indicator: "bulle", bubbleStyle: "apparence", bubbleSize: "taille", bubbleColor: "couleur", bubbleCustomColor: "personnalisée", bubbleStroke: "épaisseur", bubbleOpacity: "opacité", bubbleBlur: "flou", reduceMotion: "mouvement", report: "rapport", resetAll: "réinitialiser" };
const typo = { active: "swipr", touchpad: "touchpda", touchscreen: "touchscren", reachMm: "sensitivty", flick: "flikcs", angle: "levle", edgeOnly: "edgee", invert: "directoins", forward: "forwrd", appMode: "evrywhere", excluded: "excluded", onlyApps: "includ", pauseFullscreen: "fulscreen", action: "keybaord", indicator: "bubbel", bubbleStyle: "styel", bubbleSize: "sizee", bubbleColor: "colour", bubbleCustomColor: "custm", bubbleStroke: "thikness", bubbleOpacity: "opacty", bubbleBlur: "blurr", reduceMotion: "motoin", report: "diagnostc", resetAll: "resett" };
for (const s of Sec.visibleSettings()) {
    eq(keys(s.label).includes(s.key), true, "English name finds " + s.key);
    eq(keys(french[s.key]).includes(s.key), true, "French synonym finds " + s.key);
    eq(keys(typo[s.key]).includes(s.key), true, "one typo finds " + s.key);
}

// What a user would type
eq(first("sensitivity"), "reachMm", "sensitivity lands on the slider");
eq(first("firefox"), "excluded", "firefox lands on the apps left alone");
eq(first("alt"), "action", "alt lands on the action");
eq(first("natural"), "invert", "natural lands on swap directions");
eq(first("diagonal"), "angle", "diagonal lands on how level");
eq(Se.find("bulle")[0].section, "appearance", "bulle opens Appearance");
eq(first("rapport bug"), "report", "two words, both found");
eq([first("thickness"), first("opacity"), first("blur"), first("transparence"), first("verre")], ["bubbleStroke", "bubbleOpacity", "bubbleBlur", "bubbleOpacity", "bubbleBlur"], "the knobs every style shares");
eq([first("custom"), first("reset"), Se.find("reset")[0].section], ["bubbleCustomColor", "resetAll", "help"], "the custom colour, and the way back to the defaults");

// A style's own knob is found under its style's name; one of a style not chosen lands on the cards
const St = load("ui/Styles.js");
const all = Se.prepare(Sec.searchable());
for (const k of St.knobSettings())
    eq(Se.find(k.label, all).map(r => r.key).includes(k.key), true, "a style's knob is found: " + k.key);
const sample = Se.prepare(Sec.SETTINGS.concat([{ key: "sling_tension", section: "appearance", label: "Sling: Tension", help: "How hard the elastic pulls back", words: ["spring", "ressort"], anchor: "bubbleStyle" }]));
eq([Se.find("tension", sample)[0].key, Se.find("ressort", sample)[0].key, Se.find("sling tension", sample)[0].section], ["sling_tension", "sling_tension", "appearance"], "a knob by its name, a synonym, and its style's name");
eq([keys(""), keys("   "), keys(null), keys("zzzzqq")], [[], [], [], []], "empty, blank, bad and no result");
eq(Se.find("a".repeat(500)), [], "a very long query is cut, no crash");
done();
