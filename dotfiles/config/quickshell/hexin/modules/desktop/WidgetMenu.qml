import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

// Right-click menu for a desktop widget. It lives inside the desktop layer so
// it can appear right next to the widget without opening another surface.
Rectangle {
    id: root

    property string widgetId: ""
    property string title: ""
    property bool clockWidget: false
    property string clockStyle: "bold"
    property real scaleValue: 1.0
    property bool snapToGrid: true

    signal styleSelected(string style)
    signal scaleSelected(real scale)
    signal resetPosition()
    signal hideWidget()

    width: 270
    height: menu.implicitHeight + 24
    radius: Theme.radiusSmall + 2
    color: Theme.cardStrong
    border.width: 1
    border.color: Theme.border

    // Swallow clicks on the menu surface so they do not reach the dismiss
    // layer behind it.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
    }

    ColumnLayout {
        id: menu

        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 12
        }
        spacing: 10

        Txt {
            text: root.title
            font.bold: true
            Layout.fillWidth: true
        }

        ColumnLayout {
            visible: root.clockWidget
            Layout.fillWidth: true
            spacing: 6

            Txt {
                text: "Clock style"
                color: Theme.subtext
                font.pixelSize: Theme.fontSmall
                Layout.fillWidth: true
            }

            Row {
                spacing: 6

                Repeater {
                    model: [
                        {
                            label: "Bold",
                            value: "bold"
                        },
                        {
                            label: "Regular",
                            value: "regular"
                        },
                        {
                            label: "Light",
                            value: "light"
                        },
                        {
                            label: "Italic",
                            value: "italic"
                        }
                    ]

                    MenuChip {
                        required property var modelData
                        label: modelData.label
                        on: root.clockStyle === modelData.value
                        onClicked: root.styleSelected(modelData.value)
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            Txt {
                text: "Size"
                color: Theme.subtext
                font.pixelSize: Theme.fontSmall
                Layout.fillWidth: true
            }

            Row {
                spacing: 6

                Repeater {
                    model: [0.8, 1.0, 1.2, 1.4]

                    MenuChip {
                        required property real modelData
                        label: modelData.toFixed(1) + "×"
                        on: Math.abs(root.scaleValue - modelData) < 0.01
                        onClicked: root.scaleSelected(modelData)
                    }
                }
            }
        }

        Txt {
            visible: !root.snapToGrid
            text: "Grid snapping is off"
            color: Theme.subtext
            font.pixelSize: Theme.fontSmall
            Layout.fillWidth: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            ActionButton {
                label: "Reset position"
                glyph: Icons.refresh
                Layout.fillWidth: true
                onClicked: root.resetPosition()
            }
            ActionButton {
                label: "Hide"
                glyph: Icons.close
                danger: true
                onClicked: root.hideWidget()
            }
        }
    }
}
