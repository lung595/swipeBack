import QtQuick
import qs.Common
import qs.DCommon.Widgets

// Title and description of a setting row. Both take the width they are given and wrap
// there, never elide: that is what keeps a narrow page readable.
// Copied from Sands (lung595/Sands, same author, MIT), without its battery chip.
Column {
    id: root

    required property string title
    property string description: ""
    // The row's value is not its default: the title shows a way back to it
    property bool changed: false

    signal reset

    spacing: Theme.spacingXS

    Item {
        width: parent.width
        height: name.implicitHeight

        // The button's room is kept free at all times, so a title never rewraps as it comes
        StyledText {
            id: name
            width: parent.width - undo.width - Theme.spacingS
            text: root.title
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.Medium
            color: Theme.surfaceText
            wrapMode: Text.WordWrap
            elide: Text.ElideNone
        }

        // Taller than the title and centred on it, so the row keeps its height as it comes
        DActionButton {
            id: undo
            objectName: "reset"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.changed
            iconName: "restart_alt"
            tooltipText: "Back to default"
            onClicked: root.reset()
        }
    }

    StyledText {
        width: parent.width
        text: root.description
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
        elide: Text.ElideNone
        visible: root.description !== ""
    }
}
