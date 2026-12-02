// Report.js: the anonymous report says what it should and nothing more.
// Run with: gjs tests/settings-report.test.js (or sh tests/run.sh)
imports.searchPath.unshift(imports.gi.GLib.path_get_dirname(imports.system.programPath));
const { load, eq, done } = imports.harness;
const R = load("components/settings/Report.js");

const gathered = R.parse("plugin=0.2.0\ndms=dms v2.1.2\nniri=niri 26.04 (abc)\nlibinput=1.32.0\n"
    + 'status={"active":true,"paused":false,"touchpad":true,"reading":true,"buttons":true,"focused":"org.secret.App","last":"back","acted":3,"recent":[{"mm":24,"speed":368,"end":"forward"},{"mm":9,"speed":40,"end":"none"}]}\n');
eq([gathered.plugin, gathered.dms, gathered.libinput], ["0.2.0", "dms v2.1.2", "1.32.0"], "parse: name=value lines");
const text = R.build(gathered, { active: true, reachMm: 30, excluded: "firefox, zen, my.private.app", onlyApps: "" });
eq(text.split("\n"), [
    "swipeBack report",
    "plugin 0.2.0 · dms v2.1.2 · niri 26.04 (abc) · libinput 1.32.0",
    "status: active yes, paused no, touchpad yes, reading yes, buttons yes, last back, acted 3",
    "settings: active true, reachMm 30, excluded 3 apps, onlyApps 0 apps",
    "last swipes (mm, mm/s, end): 24 368 forward; 9 40 none"
], "the whole report");
eq([text.includes("secret"), text.includes("private"), text.includes("firefox")], [false, false, false], "no app id: not the focused one, not the lists");
eq(R.build(R.parse("status=\n"), {}).split("\n")[2], "status: not read", "a status that could not be read");
eq(R.build(R.parse("status=not json\n"), {}).split("\n").slice(1), ["plugin ? · dms ? · niri ? · libinput ?", "status: not read", "settings: ", "last swipes (mm, mm/s, end): none"], "nothing gathered");
eq(R.view("idle").button, "Copy report", "button at rest");
eq([R.view("collecting").button, R.view("copied").button, R.view("copied-history").help, R.view("none").help], ["Collecting…", "Copied", R.HELP_IN_HISTORY, R.HELP_NONE], "button and help per phase");
eq(R.ISSUES_URL.startsWith("https://github.com/lung595/swipeBack/"), true, "issues of this repo");
done();
