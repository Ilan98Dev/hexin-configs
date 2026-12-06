import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.config
import qs.services
import qs.components

// Wi-Fi, Bluetooth, Ethernet and VPN. Everything here talks to NetworkManager
// and BlueZ through the same services the bar and control panel use.
SettingsPage {
    id: page

    title: "Connectivity"
    subtitle: "Wi-Fi, Bluetooth, wired networks and VPN profiles."

    property string pendingSsid: ""
    property string password: ""
    property bool passwordFailed: false

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var btDevices: {
        if (!Bluetooth.devices)
            return [];
        return Bluetooth.devices.values
            .filter(d => d.paired || d.connected || (adapter && adapter.discovering))
            .slice()
            .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || String(a.name || "").localeCompare(String(b.name || "")));
    }
    readonly property var ethernet: Net.devices.filter(d => d.type === "ethernet")

    Component.onCompleted: Net.refresh(true)

    Connections {
        target: Net
        function onFailedSsidChanged() {
            if (Net.failedSsid === "")
                return;
            page.pendingSsid = Net.failedSsid;
            page.password = "";
            page.passwordFailed = true;
        }
    }

    SectionLabel {
        text: "Wi-Fi"
    }

    SettingRow {
        visible: Net.hasWifi
        title: "Wi-Fi"
        description: Net.wifiEnabled ? (Net.type === "wifi" && Net.name !== "" ? "Connected to " + Net.name : "On, not connected") : "Radio off"

        Toggle {
            checked: Net.wifiEnabled
            onToggled: v => Net.setWifi(v)
        }
    }

    Card {
        visible: Net.hasWifi && Net.wifiEnabled
        Layout.fillWidth: true
        spacing: 2

        RowLayout {
            Layout.fillWidth: true

            Txt {
                text: Net.connecting !== "" ? "Connecting to " + Net.connecting + "…" : "Available networks"
                color: Theme.subtext
                font.pixelSize: Theme.fontSmall
                Layout.fillWidth: true
            }
            IconButton {
                glyph: Icons.refresh
                size: 24
                glyphSize: Theme.fontSmall
                onClicked: Net.refresh(true)
            }
        }

        Repeater {
            model: Net.networks

            ListRow {
                required property var modelData
                Layout.fillWidth: true
                glyph: Icons.wifi
                title: modelData.ssid
                subtitle: modelData.active ? "Connected" : (modelData.secure ? "Secured · " + modelData.strength + "%" : "Open · " + modelData.strength + "%")
                active: modelData.active
                onClicked: {
                    if (modelData.active)
                        return;
                    page.pendingSsid = "";
                    page.passwordFailed = false;
                    Net.failedSsid = "";
                    Net.connectTo(modelData.ssid);
                }
            }
        }

        Txt {
            visible: Net.networks.length === 0
            text: "No networks scanned yet."
            color: Theme.subtext
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 6
            Layout.bottomMargin: 6
        }
    }

    Card {
        visible: page.pendingSsid !== ""
        Layout.fillWidth: true
        spacing: 8

        Txt {
            text: "Password for " + page.pendingSsid
            font.bold: true
        }
        Txt {
            visible: page.passwordFailed
            text: "The connection failed. Enter the network password if this network needs one."
            color: Theme.yellow
            font.pixelSize: Theme.fontSmall
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Input {
                Layout.fillWidth: true
                password: true
                placeholder: "Network password"
                text: page.password
                onCommitted: v => page.password = v
            }
            ActionButton {
                label: "Connect"
                primary: true
                enabled: page.password !== ""
                onClicked: {
                    Net.failedSsid = "";
                    Net.connectTo(page.pendingSsid, page.password);
                    page.pendingSsid = "";
                    page.passwordFailed = false;
                }
            }
            ActionButton {
                label: "Cancel"
                onClicked: {
                    Net.failedSsid = "";
                    page.pendingSsid = "";
                    page.password = "";
                    page.passwordFailed = false;
                }
            }
        }
    }

    SectionLabel {
        text: "Bluetooth"
    }

    SettingRow {
        visible: !!page.adapter
        title: "Bluetooth"
        description: !page.adapter ? "No adapter detected" : (page.adapter.enabled ? (page.adapter.discovering ? "On · scanning" : "On") : "Off")

        RowLayout {
            spacing: 8

            ActionButton {
                visible: !!page.adapter && page.adapter.enabled
                label: !!page.adapter && page.adapter.discovering ? "Stop scan" : "Scan"
                onClicked: {
                    if (!!page.adapter)
                        page.adapter.discovering = !page.adapter.discovering;
                }
            }
            Toggle {
                checked: !!page.adapter && page.adapter.enabled
                onToggled: v => {
                    if (!!page.adapter)
                        page.adapter.enabled = v;
                }
            }
        }
    }

    SettingRow {
        visible: !page.adapter
        title: "No Bluetooth adapter"
        description: "BlueZ did not report an adapter on this machine."
    }

    Card {
        visible: !!page.adapter && page.adapter.enabled
        Layout.fillWidth: true
        spacing: 2

        Txt {
            text: "Devices"
            color: Theme.subtext
            font.pixelSize: Theme.fontSmall
            Layout.leftMargin: 4
            Layout.bottomMargin: 4
        }

        Repeater {
            model: page.btDevices

            ListRow {
                required property var modelData
                Layout.fillWidth: true
                glyph: Icons.bluetooth
                title: modelData.name || modelData.address || "Unknown device"
                subtitle: modelData.connected
                    ? "Connected" + (modelData.batteryAvailable ? " · " + Math.round(modelData.battery * 100) + "%" : "")
                    : (modelData.paired ? "Paired · click to connect" : "Click to pair")
                active: modelData.connected
                onClicked: {
                    if (modelData.connected)
                        modelData.disconnect();
                    else if (modelData.paired)
                        modelData.connect();
                    else
                        modelData.pair();
                }
            }
        }

        Txt {
            visible: page.btDevices.length === 0
            text: !!page.adapter && page.adapter.discovering ? "Scanning…" : "No devices — press Scan."
            color: Theme.subtext
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 6
            Layout.bottomMargin: 6
        }
    }

    SectionLabel {
        text: "Wired"
    }

    Card {
        Layout.fillWidth: true
        spacing: 2

        Repeater {
            model: page.ethernet

            ListRow {
                required property var modelData
                Layout.fillWidth: true
                glyph: Icons.globe
                title: modelData.device + (modelData.connection !== "" ? " · " + modelData.connection : "")
                subtitle: modelData.state
                active: modelData.state.startsWith("connected")
            }
        }

        Txt {
            visible: page.ethernet.length === 0
            text: "No Ethernet adapter detected."
            color: Theme.subtext
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 6
            Layout.bottomMargin: 6
        }
    }

    SectionLabel {
        text: "VPN"
    }

    Card {
        Layout.fillWidth: true
        spacing: 2

        Repeater {
            model: Net.vpns

            ListRow {
                required property var modelData
                Layout.fillWidth: true
                glyph: Icons.globe
                title: modelData.name
                subtitle: Net.vpnBusy === modelData.name ? "Working…" : (modelData.active ? "Connected · click to disconnect" : modelData.type + " · click to connect")
                active: modelData.active
                onClicked: {
                    if (Net.vpnBusy !== "")
                        return;
                    if (modelData.active)
                        Net.disconnectVpn(modelData.name);
                    else
                        Net.connectVpn(modelData.name);
                }
            }
        }

        Txt {
            visible: Net.vpns.length === 0
            text: "No VPN profiles configured. Import one with nmcli or your VPN app."
            color: Theme.subtext
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 6
            Layout.bottomMargin: 6
        }
    }
}
