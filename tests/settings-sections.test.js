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
const rows = keys.filter(k => k !== "report");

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

// The daemon reads every key, with the same default where it spells one out
const daemon = file("SwipeBack.qml");
eq(rows.filter(k => !daemon.includes("pluginData." + k)), [], "SwipeBack.qml reads every key");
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
eq(S.SETTINGS.filter(s => s.anchor === "indicator").map(s => s.key), ["bubbleStyle", "bubbleSize", "bubbleColor"], "the bubble rows hide behind its switch");
eq((sectionFile("Appearance").match(/visible: indicator\.value/g) || []).length, 3, "the page hides the three of them with it");
eq(S.SETTINGS.filter(s => s.anchor === "appMode").map(s => s.key), ["excluded", "onlyApps"], "the two app lists hang on the mode");
for (const sec of S.SECTIONS)
    eq(L.pathFor(sec.id) !== "", true, "logo drawn for " + sec.id);

// The style cards come from ui/Styles.js, whose first style is the default
eq(St.STYLES[0].id, S.defaultOf("bubbleStyle"), "the default style is the first of Styles.js");
eq(/options: Styles\.STYLES\.map/.test(sectionFile("Appearance")), true, "the cards are built from Styles.js");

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
