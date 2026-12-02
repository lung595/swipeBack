// Search.js on swipeBack's table. Run with: gjs tests/settings-search.test.js (or sh tests/run.sh)
imports.searchPath.unshift(imports.gi.GLib.path_get_dirname(imports.system.programPath));
const { load, eq, done } = imports.harness;
const Se = load("components/settings/Search.js");
const Sec = load("components/settings/Sections.js");

const keys = q => Se.find(q).map(r => r.key);
const first = q => keys(q)[0];

// Every setting is found by its English name, a French synonym and one typo
const french = { active: "activer", reachMm: "sensibilité", flick: "rapide", angle: "rigueur", invert: "inverser", forward: "avant", appMode: "partout", excluded: "exclure", onlyApps: "inclure", pauseFullscreen: "plein écran", action: "clavier", indicator: "bulle", bubbleStyle: "apparence", bubbleSize: "taille", bubbleColor: "couleur", reduceMotion: "mouvement", report: "rapport" };
const typo = { active: "swipr", reachMm: "sensitivty", flick: "flikcs", angle: "levle", invert: "directoins", forward: "forwrd", appMode: "evrywhere", excluded: "excluded", onlyApps: "includ", pauseFullscreen: "fulscreen", action: "keybaord", indicator: "bubbel", bubbleStyle: "styel", bubbleSize: "sizee", bubbleColor: "colour", reduceMotion: "motoin", report: "diagnostc" };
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
eq([keys(""), keys("   "), keys(null), keys("zzzzqq")], [[], [], [], []], "empty, blank, bad and no result");
eq(Se.find("a".repeat(500)), [], "a very long query is cut, no crash");
done();
