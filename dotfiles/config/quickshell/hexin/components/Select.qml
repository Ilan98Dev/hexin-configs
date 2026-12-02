import QtQuick
import QtQuick.Controls
import qs.config
import qs.components

// Compact dropdown for option lists that are too long for Segmented.
// options: [{ label: "1920×1080 @ 60 Hz", value: "1920x1080@60.00Hz" }, ...]
Rectangle {
    id: root

    property var options: []
    property var current

    signal selected(var value)

    readonly property string currentLabel: {
        for (let i = 0; i < options.length; i++)
            if (options[i].value === current)
                return options[i].label;
        return options.length > 0 ? options[0].label : "—";
    }

    implicitWidth: Math.max(110, label.implicitWidth + 46)
    implicitHeight: 34
    radius: Theme.radiusSmall
    color: ma.containsMouse ? Theme.hover : Theme.card
    border.width: 1
    border.color: pop.opened ? Theme.accent : Theme.border

    Behavior on color {
        ColorAnimation {
            duration: Theme.animFast
        }
    }

    Txt {
        id: label
        anchors {
            left: parent.left
            leftMargin: 12
            right: chevron.left
            rightMargin: 6
            verticalCenter: parent.verticalCenter
        }
        text: root.currentLabel
        elide: Text.ElideRight
        font.pixelSize: Theme.fontSmall + 1
    }
    Glyph {
        id: chevron
        anchors {
            right: parent.right
            rightMargin: 10
            verticalCenter: parent.verticalCenter
        }
        text: Icons.chevronDown
        color: Theme.subtext
        font.pixelSize: Theme.fontSmall
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: pop.opened ? pop.close() : pop.open()
    }

    Popup {
        id: pop

        x: 0
        y: root.height + 4
        width: Math.max(root.width, 220)
        height: Math.min(300, Math.max(36, list.contentHeight + 8))
        padding: 4
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        background: Rectangle {
            color: Theme.mantle
            radius: Theme.radiusSmall
            border.width: 1
            border.color: Theme.border
        }

        contentItem: ListView {
            id: list
            clip: true
            model: root.options
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                required property var modelData
                readonly property bool on: modelData.value === root.current

                width: ListView.view ? ListView.view.width : 0
                height: 32
                radius: Math.max(3, Theme.radiusSmall - 2)
                color: on ? Theme.accentSoft : (itemMa.containsMouse ? Theme.hover : "transparent")

                Txt {
                    anchors {
                        left: parent.left
                        leftMargin: 10
                        right: parent.right
                        rightMargin: 10
                        verticalCenter: parent.verticalCenter
                    }
                    text: modelData.label
                    color: parent.on ? Theme.accent : Theme.text
                    elide: Text.ElideRight
                    font.pixelSize: Theme.fontSmall + 1
                }
                MouseArea {
                    id: itemMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.selected(modelData.value);
                        pop.close();
                    }
                }
            }
        }
    }
}
