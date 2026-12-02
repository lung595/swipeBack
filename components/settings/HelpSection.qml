import QtQuick
import qs.Common
import qs.DCommon.Widgets

// The "Help" section: the command that tells what the plugin sees, the report row, then the
// way back to every default
Column {
    width: parent.width
    spacing: Theme.spacingL

    StyledText {
        width: parent.width
        wrapMode: Text.WordWrap
        color: Theme.surfaceVariantText
        font.pixelSize: Theme.fontSizeSmall
        text: "Command line: dms ipc call swipeBack status tells whether the touchpad is read, the last swipe and the last ten as numbers."
    }

    CopyReport {}

    ResetAll {}
}
