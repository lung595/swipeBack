.pragma library
.import "AppList.js" as AppList

// The anonymous report of the Help section: what the "Copy report" row says, and the text it
// copies. Versions, states, the settings and the last swipes as numbers; never an app id
// (the app lists are given as counts, the focused window is left out). Pure, tested by
// tests/settings-report.test.js. The words follow Sands' ReportRow.js (same author, MIT).

// Opened on click only; never carries the report
var ISSUES_URL = "https://github.com/lung595/swipeBack/issues/new";

var TITLE = "Anonymous report";
var HELP = "Versions, states, settings and your last swipes as numbers, never an app name. It stays on this PC until you paste it.";
var HELP_COPIED = "Report copied. Read it, then paste it in a GitHub issue.";
// Only the fallback (dms clipboard copy) worked: the text is in the history too
var HELP_IN_HISTORY = "Report copied, and kept in the DMS clipboard history: delete it there once pasted.";
var HELP_NONE = "The report could not be copied. Install wl-clipboard, or run dms ipc call swipeBack status in a terminal.";

// The words of the row in a phase: "idle", "collecting", "copied", "copied-history", "none"
function view(phase) {
    return {
        "button": phase === "collecting" ? "Collecting…" : (phase.startsWith("copied") ? "Copied" : "Copy report"),
        "help": phase === "copied" ? HELP_COPIED : phase === "copied-history" ? HELP_IN_HISTORY : phase === "none" ? HELP_NONE : HELP
    };
}

// The `name=value` lines the gather script prints, as an object
function parse(text) {
    const out = {};
    for (const line of String(text ?? "").split("\n")) {
        const at = line.indexOf("=");
        if (at > 0)
            out[line.slice(0, at)] = line.slice(at + 1).trim();
    }
    return out;
}

function _status(json) {
    let s = null;
    try {
        s = JSON.parse(json);
    } catch (e) {
        return { "line": "status: not read", "recent": [] };
    }
    if (!s || typeof s !== "object")
        return { "line": "status: not read", "recent": [] };
    const yes = v => v === true ? "yes" : v === false ? "no" : "?";
    return {
        "line": "status: active " + yes(s.active) + ", paused " + yes(s.paused) + ", touchpad " + yes(s.touchpad) + ", reading " + yes(s.reading) + ", buttons " + yes(s.buttons) + ", last " + (s.last || "-") + ", acted " + (Number(s.acted) || 0),
        "recent": Array.isArray(s.recent) ? s.recent : []
    };
}

// The report: `gathered` from parse(), `settings` as { key: value } of the settings page
function build(gathered, settings) {
    const g = gathered || {};
    const st = _status(g.status || "");
    const set = [];
    for (const key of Object.keys(settings || {})) {
        const v = settings[key];
        set.push(key === "excluded" || key === "onlyApps" ? key + " " + AppList.entries(v).length + " apps" : key + " " + v);
    }
    const lines = [
        "swipeBack report",
        "plugin " + (g.plugin || "?") + " · " + (g.dms || "dms ?") + " · " + (g.niri || "niri ?") + " · libinput " + (g.libinput || "?"),
        st.line,
        "settings: " + set.join(", "),
        "last swipes (mm, mm/s, end): " + (st.recent.length ? st.recent.map(r => (Number(r.mm) || 0) + " " + (Number(r.speed) || 0) + " " + (r.end === "back" || r.end === "forward" ? r.end : "none")).join("; ") : "none")
    ];
    return lines.join("\n");
}
