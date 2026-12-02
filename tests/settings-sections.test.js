// Sections.js and AppList.js tests: the table, the page and the daemon agree.
// Run with: gjs tests/settings-sections.test.js (or sh tests/run.sh)
imports.searchPath.unshift(imports.gi.GLib.path_get_dirname(imports.system.programPath));
const { load, read: file, eq, done } = imports.harness;
const S = load("components/settings/Sections.js");
const L = load("components/settings/SectionLogos.js");
const A = load("components/settings/AppList.js");
const St = load("ui/Styles.js");

const names = ["Gesture", "Apps", "Appearance"];
const sectionFile = n => file("components/settings/" + n + "Section.qml");
const qml = names.map(sectionFile).join("\n");
const keys = S.SETTINGS.map(s => s.key);
// The rows with a value; the others are the Help section's buttons
const rows = S.SETTINGS.filter(s => s.default !== undefined).map(s => s.key);

// Every key is in the table once, and every row of the page is in the table
eq(new Set(keys).size, keys.length, "no key is listed twice");
const inQml = [...qml.matchAll(/settingKey:\s*"(\w+)"/g)].map(m => m[1]);
eq(inQml.slice().sort(), rows.slice().sort(), "the page has a row for every setting, and only those");

// Defaults and labels live twice (table and row): a drift fails here
const block = k => qml.split(/settingKey:/).find(x => x.trim().startsWith('"' + k + '"'));
const qmlDefault = k => {
    const m = block(k).match(/defaultValue:\s*([^\n]+)/);
    return m ? JSON.parse(m[1].trim()) : undefined;
};
const qmlLabel = k => (block(k).match(/\n\s*label:\s*"((?:[^"\\]|\\.)*)"/) || [])[1];
for (const k of rows) {
    eq(qmlDefault(k), S.defaultOf(k), "default matches the row: " + k);
    eq(qmlLabel(k), S.SETTINGS.find(s => s.key === k).label, "label matches the row: " + k);
}

// The daemon reads every key, with the same default where it spells one out: the gesture's in
// SwipeBack.qml, the bubble's where it is drawn for the daemon and the preview alike
const daemon = file("SwipeBack.qml") + file("ui/Stage.qml");
eq(rows.filter(k => !daemon.includes("pluginData." + k)), [], "SwipeBack.qml and ui/Stage.qml read every key");
const common = ["bubbleStyle", "bubbleSize", "bubbleColor", "bubbleCustomColor", "bubbleStroke", "bubbleOpacity", "bubbleBlur", "reduceMotion"];
eq(common.filter(k => !file("ui/Stage.qml").includes("pluginData." + k)), [], "ui/Stage.qml reads every knob the styles share");
eq(common.filter(k => k !== "bubbleSize" && !new RegExp("pluginData\\." + k + " \\?\\? ").test(daemon)), [], "and spells out a default for each (the size is a table)");
for (const k of rows) {
    const m = daemon.match(new RegExp("pluginData\\." + k + " \\?\\? (\"[^\"]*\"|true|false|\\d+)"));
    if (m)
        eq(JSON.parse(m[1]), S.defaultOf(k), "the daemon's default is the page's: " + k);
}

// The rows come in the order of the table, so the search and the page agree
const keysIn = n => [...sectionFile(n).matchAll(/settingKey:\s*"(\w+)"/g)].map(m => m[1]);
for (const n of names)
    eq(keysIn(n), S.settingsOf(n.toLowerCase()).map(s => s.key), "rows in table order: " + n);

// Every setting has a known section, a label, a help and words; anchors name a real key
const ids = S.SECTIONS.map(s => s.id);
eq(ids, ["gesture", "apps", "appearance", "help"], "section order");
eq(S.visibleSections().map(s => s.id), ids, "every section has a setting");
eq(S.SETTINGS.filter(s => !ids.includes(s.section)).map(s => s.key), [], "every setting has a known section");
eq(S.SETTINGS.filter(s => !s.words.length || !s.help || !s.label).map(s => s.key), [], "label, help and words are filled");
eq(S.SETTINGS.filter(s => s.anchor && !keys.includes(s.anchor)).map(s => s.key), [], "anchors name a real key");
eq(S.SETTINGS.filter(s => s.anchor === "indicator").map(s => s.key), ["bubbleStyle", "bubbleSize", "bubbleColor", "bubbleStroke", "bubbleOpacity", "bubbleBlur", "reduceMotion"], "the bubble rows hide behind its switch");
eq((sectionFile("Appearance").match(/visible: indicator\.value/g) || []).length, 2, "the page hides the style cards and the customize group with it");
eq(S.SETTINGS.filter(s => s.anchor === "bubbleColor").map(s => s.key), ["bubbleCustomColor"], "the custom colour hangs on the colour");
eq(/visible: colour\.value === "custom"/.test(sectionFile("Appearance")), true, "and shows only when it is asked for");

// The sliders' ranges are the ones ui/Stage.qml keeps a saved value within
const range = k => ["minimum", "maximum"].map(n => Number(block(k).match(new RegExp(n + ":\\s*(\\d+)"))[1]));
const kept = k => file("ui/Stage.qml").match(new RegExp("Math\\.max\\((\\d+), Math\\.min\\((\\d+), Number\\(pluginData\\." + k)).slice(1, 3).map(Number);
for (const k of ["bubbleStroke", "bubbleOpacity"])
    eq(kept(k), range(k), "the slider's range is the one kept: " + k);

// Reset: every row offers its default back, and the page's two wider resets are there
const settingRows = ["SwitchRow", "ChoiceRow", "SliderRow", "CardChoice", "ColorRow", "AppListRow"];
eq(settingRows.filter(n => !/changed: root\.ready && root\.value !== root\.defaultValue\n\s*onReset: root\.value = root\.defaultValue/.test(file("components/settings/" + n + ".qml"))), [], "every kind of row can go back to its default");
eq(/onClicked: section\.resetStyle\(\)/.test(sectionFile("Appearance")), true, "reset this style");
eq(/ResetAll \{\}/.test(sectionFile("Help")), true, "reset everything, in Help");
eq(/if \(root\.asking\)\s*SettingHost\.reset/.test(file("components/settings/ResetAll.qml")), true, "which asks before it resets");

// The rehearsal: no button, no bubble at the edge, and the settings' preview drives it
eq(/if \(rehearsal\)\s*return;[\s\S]*injector\.write/.test(file("SwipeBack.qml")), true, "a rehearsed swipe ends before the button");
eq(/on: root\.indicator && !root\.rehearsal/.test(file("SwipeBack.qml")), true, "and shows no bubble at the edge");
eq(/daemon\.rehearser = preview/.test(file("components/settings/Preview.qml")), true, "the preview is what the daemon rehearses for");
eq(S.SETTINGS.filter(s => s.anchor === "appMode").map(s => s.key), ["excluded", "onlyApps"], "the two app lists hang on the mode");
for (const sec of S.SECTIONS)
    eq(L.pathFor(sec.id) !== "", true, "logo drawn for " + sec.id);

// The style cards come from ui/Styles.js, whose first style is the default
eq(St.STYLES[0].id, S.defaultOf("bubbleStyle"), "the default style is the first of Styles.js");
eq(/options: Styles\.STYLES\.map/.test(sectionFile("Appearance")), true, "the cards are built from Styles.js");
eq(/model: Styles\.knobs\(own\.styleId\)/.test(sectionFile("Appearance")), true, "and each style's own rows from its knobs");

// Helpers
eq([S.sectionOf("angle"), S.sectionOf("action"), S.sectionOf("nope")], ["gesture", "apps", ""], "section of a key");

// The app lists
eq(A.entries(" firefox,, zen  gimp "), ["firefox", "zen", "gimp"], "entries: commas and spaces");
eq(A.add("firefox, zen", "org.gnome.Nautilus"), "firefox, zen, org.gnome.Nautilus", "add at the end");
eq(A.add("", "kitty"), "kitty", "add to an empty list");
eq(A.add("librewolf", "io.gitlab.librewolf-community"), "librewolf", "an entry that covers the id leaves the list as it was");
eq(A.add("firefox", ""), "firefox", "nothing to add");
eq(A.offers(["kitty", "firefox", "Kitty", "", "org.mozilla.firefox", "alacritty"], "firefox"), ["alacritty", "kitty"], "offers: once each, sorted, not covered");
done();
