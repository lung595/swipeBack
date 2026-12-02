import QtQuick
import Quickshell.Io
import qs.Common
import qs.DCommon.Widgets
import "Report.js" as Report
import "Sections.js" as Sections
import "SettingHost.js" as SettingHost

// The "Copy report" row: gathers the versions and the daemon's status when pressed (nothing
// runs before), builds the anonymous report (Report.js) and copies it with wl-copy
// --sensitive, which keeps it out of DMS's clipboard history; DMS's own copy is the fallback.
// Never online: the issue button only opens GitHub's new-issue page. Sands' row, made plain
// (lung595/Sands components/settings/CopyReport.qml, same author, MIT).
Column {
    id: root

    // Found by search under this key
    readonly property string settingKey: "report"
    // "idle", "collecting", "copied", "copied-history" or "none"
    property string phase: "idle"
    readonly property var view: Report.view(phase)

    function press() {
        if (phase === "collecting")
            return;
        phase = "collecting";
        gather.running = true;
    }

    // Every setting with a default, as saved (the report gives the app lists as counts)
    function settings() {
        const host = SettingHost.find(root);
        const out = {};
        for (const s of Sections.SETTINGS) {
            if (s.default !== undefined)
                out[s.key] = host ? host.loadValue(s.key, s.default) : s.default;
        }
        return out;
    }

    function copy(gathered) {
        copier.text = Report.build(Report.parse(gathered), settings());
        copier.stdinEnabled = true;
        copier.running = true;
    }

    width: parent ? parent.width : 0
    spacing: Theme.spacingS

    SettingLabel {
        width: parent.width
        title: Report.TITLE
        description: root.view.help
    }

    Flow {
        width: parent.width
        spacing: Theme.spacingS

        DButton {
            text: root.view.button
            iconName: root.phase.startsWith("copied") ? "check" : "content_copy"
            variant: "outlined"
            enabled: root.phase !== "collecting"
            onClicked: root.press()
        }

        DButton {
            text: "Open an issue"
            iconName: "open_in_new"
            variant: "text"
            onClicked: Qt.openUrlExternally(Report.ISSUES_URL)
        }
    }

    // One name=value line each; a tool that hangs is cut at 3 s, a missing one leaves its value empty
    Process {
        id: gather

        command: ["sh", "-c", "v() { timeout 3 \"$@\" 2>/dev/null | head -n 1; }\n"
            + "printf 'plugin=%s\\n' \"$(sed -n 's/.*\"version\": *\"\\([^\"]*\\)\".*/\\1/p' \"$1\" | head -n 1)\"\n"
            + "printf 'dms=%s\\n' \"$(v dms version)\"\n"
            + "printf 'niri=%s\\n' \"$(v niri --version)\"\n"
            + "printf 'libinput=%s\\n' \"$(v libinput --version)\"\n"
            + "printf 'status=%s\\n' \"$(v dms ipc call swipeBack status)\"\n",
            "sh", Paths.strip(Qt.resolvedUrl("../../plugin.json"))]
        stdout: StdioCollector {
            onStreamFinished: root.copy(text)
        }
    }

    // The text goes in by standard input, never on the command line. Exit 0: copied, kept out
    // of the history; 3: copied by the fallback, so in the history; else nothing worked.
    Process {
        id: copier

        property string text: ""

        command: ["sh", "-c", "t=$(cat); printf %s \"$t\" | wl-copy --sensitive >/dev/null 2>&1 && exit 0; printf %s \"$t\" | dms clipboard copy >/dev/null 2>&1 && exit 3; exit 1"]
        onStarted: {
            write(text);
            stdinEnabled = false;
        }
        onExited: code => {
            text = "";
            root.phase = code === 0 ? "copied" : code === 3 ? "copied-history" : "none";
        }
    }

    // Runs only while "Copied" is shown
    Timer {
        running: root.phase.startsWith("copied")
        interval: 4000
        onTriggered: root.phase = "idle"
    }
}
