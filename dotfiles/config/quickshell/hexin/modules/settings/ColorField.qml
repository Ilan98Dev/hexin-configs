import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components

// One hex colour in Settings > Lockscreen. An empty value means "follow the
// active desktop palette", which the placeholder shows.
RowLayout {
    id: root

    property string label: ""
    property string value: ""
    property string effective: "#000000"

    signal edited(string value)

    readonly property bool valid: root.value === "" || /^#[0-9a-fA-F]{6}$/.test(root.value)
    readonly property color swatch: (root.valid && root.value.length > 0) ? root.value : root.effective

    spacing: 8

    // Follow desktop clears the value from outside the field, so push it back
    // into the Input (typing breaks the initial text binding).
    onValueChanged: field.text = root.value

    Txt {
        text: root.label
        color: Theme.subtext
        Layout.preferredWidth: 78
        elide: Text.ElideRight
    }

    Rectangle {
        width: 24
        height: 24
        radius: 6
        color: root.swatch
        border.width: 1
        border.color: Theme.border
        Layout.alignment: Qt.AlignVCenter
    }

    Input {
        id: field
        Layout.preferredWidth: 112
        text: root.value
        placeholder: root.effective
        valid: root.valid
        onCommitted: v => {
            if (v === "" || /^#[0-9a-fA-F]{6}$/.test(v))
                root.edited(v.toLowerCase());
        }
    }

    Txt {
        visible: root.value.length === 0
        text: "auto"
        color: Theme.subtext
        opacity: 0.7
        font.pixelSize: Theme.fontSmall
    }
}
