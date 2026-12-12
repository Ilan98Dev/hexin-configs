import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import qs.components

// SUPER + W — Ryoku-inspired wallpaper switcher.
//
// Showcase mode pairs a large preview hero with a horizontal thumbnail belt
// and a gliding accent highlight ring; Grid mode shows thumbnails in rows.
// Keyboard focus is held on the search box via FocusScope so arrow keys,
// Tab/Shift+Tab, Home/End, PageUp/PageDown, Enter, Ctrl+R, Ctrl+L and Esc
// work immediately on open without clicking first.
FocusScope {
    id: root

    property int maxHeight: 800

    readonly property string folder: Config.wallpaper.folder.replace(/^~/, Quickshell.env("HOME") || "")
    readonly property bool isShowcase: (Config.wallpaper.pickerLayout || "showcase") === "showcase"
    readonly property string sortOrder: Config.wallpaper.pickerSort || "newest"
    readonly property int gridCols: 4

    property var entries: [] // [{ path, name, title, ext, mtime }]
    property string query: ""
    property int selectedIndex: 0
    property bool userNavigated: false
    property var dimCache: ({})
    property string selectedResolution: ""

    readonly property var sortedEntries: {
        const defEntry = {
            isDefault: true,
            path: "",
            name: "Default",
            title: "Hexin Default",
            ext: "BUILT-IN",
            mtime: 0,
            source: Config.defaultWallpaper.toString()
        };
        const items = (root.entries || []).slice();
        if (root.sortOrder === "name")
            items.sort((a, b) => a.name.toLowerCase().localeCompare(b.name.toLowerCase()));
        else if (root.sortOrder === "oldest")
            items.sort((a, b) => a.mtime - b.mtime);
        else
            items.sort((a, b) => b.mtime - a.mtime);
        return [defEntry].concat(items);
    }

    readonly property var filteredEntries: {
        const q = root.query.trim().toLowerCase();
        if (q === "")
            return root.sortedEntries;
        return root.sortedEntries.filter(e =>
            e.name.toLowerCase().includes(q) ||
            e.title.toLowerCase().includes(q) ||
            e.ext.toLowerCase().includes(q));
    }

    readonly property var selectedEntry: {
        const list = root.filteredEntries;
        if (!list || list.length === 0)
            return null;
        const idx = Math.max(0, Math.min(list.length - 1, root.selectedIndex));
        return list[idx];
    }

    implicitWidth: 840
    implicitHeight: Math.min(maxHeight, col.implicitHeight + 28)

    Behavior on implicitHeight {
        NumberAnimation {
            duration: Theme.anim
            easing.type: Easing.OutCubic
        }
    }

    function isActiveEntry(entry) {
        if (!entry)
            return false;
        if (entry.isDefault)
            return Config.wallpaper.type === "default";
        return Config.wallpaper.type === "image" && Config.wallpaper.image === entry.path;
    }

    function applyEntry(entry) {
        if (!entry)
            return;
        if (entry.isDefault) {
            Config.wallpaper.type = "default";
        } else if (entry.path && entry.path.length > 0) {
            Config.wallpaper.image = entry.path;
            Config.wallpaper.type = "image";
        } else {
            return;
        }
        Theme.requestMatugen(true);
        Panels.close();
    }

    function applySelected() {
        applyEntry(root.selectedEntry);
    }

    function pickRandom() {
        const pool = root.filteredEntries.filter(e => !isActiveEntry(e));
        const list = pool.length > 0 ? pool : root.filteredEntries;
        if (!list || list.length === 0)
            return;
        const idx = Math.floor(Math.random() * list.length);
        const chosen = list[idx];
        const realIdx = root.filteredEntries.indexOf(chosen);
        if (realIdx >= 0)
            selectIndex(realIdx);
        applyEntry(chosen);
    }

    function selectIndex(idx) {
        const count = root.filteredEntries.length;
        if (count === 0) {
            root.selectedIndex = 0;
            return;
        }
        root.userNavigated = true;
        root.selectedIndex = Math.max(0, Math.min(count - 1, idx));
        Qt.callLater(() => {
            if (grid.count > 0)
                grid.positionViewAtIndex(root.selectedIndex, GridView.Contain);
        });
    }

    function move(delta) {
        const count = root.filteredEntries.length;
        if (count === 0)
            return;
        const base = Math.max(0, Math.min(count - 1, root.selectedIndex));
        selectIndex(base + delta);
    }

    function selectCurrentActive() {
        const list = root.filteredEntries;
        if (!list || list.length === 0) {
            root.selectedIndex = 0;
            return;
        }
        const i = list.findIndex(e => isActiveEntry(e));
        root.selectedIndex = i >= 0 ? i : 0;
        Qt.callLater(() => {
            if (grid.count > 0)
                grid.positionViewAtIndex(root.selectedIndex, GridView.Center);
        });
    }

    function refresh() {
        lister.running = false;
        lister.running = true;
    }

    function focusSearch() {
        root.forceActiveFocus();
        search.forceActiveFocus();
    }

    function handleNavKey(event) {
        const modCtrl = (event.modifiers & Qt.ControlModifier) !== 0;
        if (event.key === Qt.Key_Escape) {
            if (search.text.length > 0)
                search.text = "";
            else
                Panels.close();
            return true;
        }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.applySelected();
            return true;
        }
        if (modCtrl && event.key === Qt.Key_R) {
            root.pickRandom();
            return true;
        }
        if (modCtrl && event.key === Qt.Key_L) {
            Config.wallpaper.pickerLayout = root.isShowcase ? "grid" : "showcase";
            return true;
        }
        if (event.key === Qt.Key_Tab) {
            root.move(1);
            return true;
        }
        if (event.key === Qt.Key_Backtab) {
            root.move(-1);
            return true;
        }
        if (event.key === Qt.Key_Left && (search.text.length === 0 || modCtrl || !search.activeFocus)) {
            root.move(-1);
            return true;
        }
        if (event.key === Qt.Key_Right && (search.text.length === 0 || modCtrl || !search.activeFocus)) {
            root.move(1);
            return true;
        }
        if (event.key === Qt.Key_Up) {
            root.move(root.isShowcase ? -1 : -root.gridCols);
            return true;
        }
        if (event.key === Qt.Key_Down) {
            root.move(root.isShowcase ? 1 : root.gridCols);
            return true;
        }
        if (event.key === Qt.Key_PageUp) {
            root.move(-(root.isShowcase ? 4 : root.gridCols * 2));
            return true;
        }
        if (event.key === Qt.Key_PageDown) {
            root.move(root.isShowcase ? 4 : root.gridCols * 2);
            return true;
        }
        if (event.key === Qt.Key_Home && (search.text.length === 0 || modCtrl || !search.activeFocus)) {
            root.selectIndex(0);
            return true;
        }
        if (event.key === Qt.Key_End && (search.text.length === 0 || modCtrl || !search.activeFocus)) {
            root.selectIndex(root.filteredEntries.length - 1);
            return true;
        }
        return false;
    }

    onFilteredEntriesChanged: {
        const count = root.filteredEntries.length;
        if (count === 0)
            root.selectedIndex = 0;
        else if (root.selectedIndex >= count)
            root.selectedIndex = count - 1;
    }

    onIsShowcaseChanged: {
        Qt.callLater(() => {
            grid.contentX = 0;
            grid.contentY = 0;
            if (grid.count > 0)
                grid.positionViewAtIndex(root.selectedIndex, GridView.Center);
        });
        // Restart the picker-owned timer instead of calling focusSearch()
        // directly: teardown can emit this change while the instance is being
        // unloaded, and a direct call would log "focusSearch is not a function".
        focusGuard.restart();
    }

    function resolveSelectedResolution() {
        const entry = root.selectedEntry;
        if (!entry) {
            root.selectedResolution = "";
            return;
        }
        const path = entry.isDefault
            ? String(Config.defaultWallpaper).replace(/^file:\/\//, "")
            : entry.path;
        if (!path) {
            root.selectedResolution = "";
            return;
        }
        if (root.dimCache[path] !== undefined) {
            root.selectedResolution = root.dimCache[path];
            return;
        }
        root.selectedResolution = "";
        dimDelay.targetPath = path;
        dimDelay.restart();
    }

    onSelectedEntryChanged: resolveSelectedResolution()

    Timer {
        id: dimDelay
        property string targetPath: ""
        interval: 60
        onTriggered: {
            if (!targetPath || dimProc.running)
                return;
            dimProc.pendingPath = targetPath;
            dimProc.command = [
                "sh", "-c",
                'res=""; ' +
                'if command -v identify >/dev/null 2>&1; then res=$(identify -ping -format "%w × %h" "$1" 2>/dev/null | head -1); fi; ' +
                'if [ -z "$res" ] && command -v file >/dev/null 2>&1; then res=$(file -b "$1" 2>/dev/null | grep -oE "[0-9]{3,5}[[:space:]]*x[[:space:]]*[0-9]{3,5}" | head -1 | sed "s/[[:space:]]*x[[:space:]]*/ × /"); fi; ' +
                'printf "%s" "$res"',
                "sh", targetPath
            ];
            dimProc.running = true;
        }
    }

    Process {
        id: dimProc
        property string pendingPath: ""
        onExited: {
            if (dimDelay.targetPath !== "" && dimDelay.targetPath !== dimProc.pendingPath && root.dimCache[dimDelay.targetPath] === undefined)
                dimDelay.restart();
        }
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const res = text.trim();
                const next = Object.assign({}, root.dimCache);
                next[dimProc.pendingPath] = res;
                root.dimCache = next;
                const cur = root.selectedEntry;
                const curPath = cur ? (cur.isDefault ? String(Config.defaultWallpaper).replace(/^file:\/\//, "") : cur.path) : "";
                if (curPath === dimProc.pendingPath)
                    root.selectedResolution = res;
            }
        }
    }

    Component.onCompleted: {
        selectCurrentActive();
        // The picker may be unloaded right after opening; a Qt.callLater here
        // outlives the object on reload and logs "focusSearch is not a
        // function". The timer below is destroyed with the picker, so use it.
        focusGuard.restart();
    }

    Connections {
        target: Panels
        function onActiveChanged() {
            if (Panels.active === "wallpaper") {
                root.userNavigated = false;
                root.selectCurrentActive();
                focusGuard.restart();
            }
        }
    }

    Timer {
        id: focusGuard
        interval: 40
        onTriggered: root.focusSearch()
    }

    Keys.onPressed: event => {
        if (root.handleNavKey(event))
            event.accepted = true;
    }

    Process {
        id: lister
        running: true
        command: [
            "sh", "-c",
            "find \"$1\" -maxdepth 1 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.gif' -o -iname '*.bmp' -o -iname '*.avif' \\) -printf '%T@\\t%p\\n' 2>/dev/null",
            "sh", root.folder
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const parsed = [];
                const lines = text.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i];
                    if (!line)
                        continue;
                    const tab = line.indexOf("\t");
                    if (tab < 0)
                        continue;
                    const mtime = parseFloat(line.slice(0, tab)) || 0;
                    const p = line.slice(tab + 1);
                    if (!p)
                        continue;
                    const name = p.split("/").pop() || p;
                    const dot = name.lastIndexOf(".");
                    const title = dot > 0 ? name.slice(0, dot) : name;
                    const ext = dot > 0 ? name.slice(dot + 1).toUpperCase() : "IMG";
                    parsed.push({
                        isDefault: false,
                        path: p,
                        name: name,
                        title: title,
                        ext: ext,
                        mtime: mtime,
                        source: "file://" + p
                    });
                }
                root.entries = parsed;
                if (!root.userNavigated)
                    root.selectCurrentActive();
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: Theme.bgSolid
        border.width: 1
        border.color: Theme.border
        clip: true

        Behavior on color {
            ColorAnimation {
                duration: Theme.anim
            }
        }
        Behavior on border.color {
            ColorAnimation {
                duration: Theme.anim
            }
        }

        // Swallow clicks so they don't close the panel behind us.
        MouseArea {
            anchors.fill: parent
            onClicked: root.focusSearch()
        }

        ColumnLayout {
            id: col
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 14
            }
            spacing: 10

            // ───── header ─────
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Glyph {
                    text: Icons.image
                    color: Theme.accent
                    font.pixelSize: Theme.fontLarge + 2
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Txt {
                        text: "Wallpaper"
                        font.bold: true
                        font.pixelSize: Theme.fontLarge
                    }
                    Txt {
                        text: (root.entries.length > 0 ? root.entries.length + (root.entries.length === 1 ? " image" : " images") : "Default only") + " · " + root.folder
                        color: Theme.subtext
                        font.pixelSize: Theme.fontSmall
                        elide: Text.ElideMiddle
                        Layout.fillWidth: true
                    }
                }

                Segmented {
                    options: [
                        { label: "Newest", value: "newest" },
                        { label: "Oldest", value: "oldest" },
                        { label: "Name", value: "name" }
                    ]
                    current: root.sortOrder
                    onSelected: v => {
                        Config.wallpaper.pickerSort = v;
                        root.focusSearch();
                    }
                }

                IconButton {
                    glyph: root.isShowcase ? Icons.grid : Icons.desktop
                    active: !root.isShowcase
                    size: 34
                    onClicked: {
                        Config.wallpaper.pickerLayout = root.isShowcase ? "grid" : "showcase";
                        root.focusSearch();
                    }
                }

                IconButton {
                    glyph: Icons.shuffle
                    size: 34
                    onClicked: root.pickRandom()
                }

                IconButton {
                    glyph: Icons.refresh
                    size: 34
                    onClicked: {
                        root.refresh();
                        root.focusSearch();
                    }
                }

                IconButton {
                    glyph: Icons.close
                    size: 34
                    onClicked: Panels.close()
                }
            }

            // ───── search field ─────
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 38
                radius: Theme.radiusSmall
                color: Theme.card
                border.width: 1
                border.color: search.activeFocus ? Theme.accent : Theme.border

                Behavior on border.color {
                    ColorAnimation {
                        duration: Theme.animFast
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.focusSearch()
                }

                RowLayout {
                    anchors {
                        fill: parent
                        leftMargin: 12
                        rightMargin: 10
                    }
                    spacing: 8

                    Glyph {
                        text: Icons.search
                        color: search.text.length > 0 ? Theme.accent : Theme.subtext
                        font.pixelSize: Theme.fontSize
                    }

                    TextInput {
                        id: search
                        Layout.fillWidth: true
                        focus: true
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        selectionColor: Theme.accent
                        selectedTextColor: Theme.onAccent
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true

                        onTextChanged: {
                            root.query = text;
                            root.selectedIndex = 0;
                            if (grid.count > 0)
                                grid.positionViewAtIndex(0, GridView.Beginning);
                        }

                        Keys.onPressed: event => {
                            if (root.handleNavKey(event))
                                event.accepted = true;
                        }

                        Txt {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: search.text.length === 0
                            text: "Search wallpapers… (←/→ or ↑/↓ move · Enter apply)"
                            color: Theme.subtext
                            elide: Text.ElideRight
                            width: parent.width
                        }
                    }

                    IconButton {
                        visible: search.text.length > 0
                        glyph: Icons.close
                        size: 24
                        glyphSize: Theme.fontSmall
                        onClicked: {
                            search.text = "";
                            root.focusSearch();
                        }
                    }

                    Txt {
                        text: root.filteredEntries.length
                        color: Theme.accent
                        font.bold: true
                        font.pixelSize: Theme.fontSmall + 1
                    }
                }
            }

            // ───── showcase hero preview ─────
            Rectangle {
                id: heroBox
                visible: root.isShowcase && root.selectedEntry !== null
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(250, Math.max(170, Math.round(root.maxHeight * 0.36)))
                radius: Theme.radiusSmall + 2
                color: Theme.card
                border.width: 1
                border.color: Theme.border
                clip: true

                Image {
                    id: heroImg
                    anchors.fill: parent
                    source: root.selectedEntry ? root.selectedEntry.source : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    sourceSize.width: 960
                    sourceSize.height: 540
                    opacity: status === Image.Ready ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theme.animFast
                        }
                    }
                }

                Rectangle {
                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                    }
                    height: Math.min(parent.height, 88)
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.55; color: Qt.rgba(0, 0, 0, 0.45) }
                        GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.78) }
                    }
                }

                // Active badge
                Rectangle {
                    visible: root.isActiveEntry(root.selectedEntry)
                    anchors {
                        top: parent.top
                        right: parent.right
                        margins: 12
                    }
                    height: 24
                    width: activeRow.implicitWidth + 18
                    radius: height / 2
                    color: Theme.accent

                    Row {
                        id: activeRow
                        anchors.centerIn: parent
                        spacing: 5

                        Glyph {
                            anchors.verticalCenter: parent.verticalCenter
                            text: Icons.check
                            color: Theme.onAccent
                            font.pixelSize: Theme.fontSmall
                        }
                        Txt {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "In use"
                            color: Theme.onAccent
                            font.bold: true
                            font.pixelSize: Theme.fontSmall
                        }
                    }
                }

                ColumnLayout {
                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                        margins: 14
                    }
                    spacing: 5

                    Txt {
                        Layout.fillWidth: true
                        text: root.selectedEntry ? root.selectedEntry.title : ""
                        color: "#ffffff"
                        font.bold: true
                        font.pixelSize: Theme.fontLarge + 1
                        elide: Text.ElideRight
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Rectangle {
                            implicitHeight: 22
                            implicitWidth: extTxt.implicitWidth + 16
                            radius: height / 2
                            color: Qt.rgba(1, 1, 1, 0.16)
                            Txt {
                                id: extTxt
                                anchors.centerIn: parent
                                text: root.selectedEntry ? root.selectedEntry.ext : ""
                                color: "#ffffff"
                                font.pixelSize: Theme.fontSmall
                                font.bold: true
                            }
                        }

                        Rectangle {
                            visible: root.selectedResolution !== ""
                            implicitHeight: 22
                            implicitWidth: resTxt.implicitWidth + 16
                            radius: height / 2
                            color: Qt.rgba(1, 1, 1, 0.16)
                            Txt {
                                id: resTxt
                                anchors.centerIn: parent
                                text: root.selectedResolution
                                color: "#ffffff"
                                font.pixelSize: Theme.fontSmall
                            }
                        }

                        Txt {
                            Layout.fillWidth: true
                            text: "Double-click or press Enter to apply"
                            color: Qt.rgba(1, 1, 1, 0.72)
                            font.pixelSize: Theme.fontSmall
                            elide: Text.ElideRight
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.focusSearch()
                    onDoubleClicked: root.applySelected()
                }
            }

            // ───── gallery belt / grid ─────
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: root.isShowcase
                    ? 102
                    : Math.min(340, Math.max(118, Math.ceil(Math.max(1, root.filteredEntries.length) / root.gridCols) * 116))

                GridView {
                    id: grid
                    anchors.fill: parent
                    visible: root.filteredEntries.length > 0
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    flow: root.isShowcase ? GridView.FlowTopToBottom : GridView.FlowLeftToRight
                    flickableDirection: root.isShowcase ? Flickable.HorizontalFlick : Flickable.VerticalFlick
                    cellWidth: root.isShowcase ? 164 : Math.max(160, Math.floor(width / root.gridCols))
                    cellHeight: root.isShowcase ? 100 : 116
                    cacheBuffer: cellWidth * 4
                    model: root.filteredEntries
                    currentIndex: root.selectedIndex
                    keyNavigationEnabled: false
                    highlightFollowsCurrentItem: false

                    Behavior on contentX {
                        enabled: wheelScroll.animating
                        NumberAnimation {
                            duration: Theme.animFast
                            easing.type: Easing.OutCubic
                        }
                    }

                    WheelHandler {
                        id: wheelScroll
                        property bool animating: false
                        enabled: root.isShowcase
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onWheel: event => {
                            const delta = event.pixelDelta.x || event.pixelDelta.y || ((event.angleDelta.y || event.angleDelta.x) / 120 * grid.cellWidth);
                            animating = event.pixelDelta.x === 0 && event.pixelDelta.y === 0;
                            grid.contentX = Math.max(0, Math.min(Math.max(0, grid.contentWidth - grid.width), grid.contentX - delta));
                        }
                    }

                    // Traveling accent highlight ring (Ryoku style).
                    highlight: Item {
                        id: ring
                        readonly property Item at: grid.currentItem
                        z: 4
                        x: at ? at.x : 0
                        y: at ? at.y : 0
                        width: grid.cellWidth
                        height: grid.cellHeight
                        opacity: at !== null && grid.count > 0 ? 1 : 0

                        Behavior on x {
                            NumberAnimation {
                                duration: Theme.animFast
                                easing.type: Easing.OutCubic
                            }
                        }
                        Behavior on y {
                            NumberAnimation {
                                duration: Theme.animFast
                                easing.type: Easing.OutCubic
                            }
                        }
                        Behavior on opacity {
                            NumberAnimation {
                                duration: Theme.animFast
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 3
                            radius: Theme.radiusSmall + 1
                            color: "transparent"
                            border.width: 2
                            border.color: Theme.accent
                        }
                    }

                    delegate: Item {
                        id: cell

                        required property var modelData
                        required property int index

                        readonly property bool current: grid.currentIndex === index
                        readonly property bool activeWall: root.isActiveEntry(modelData)

                        width: grid.cellWidth
                        height: grid.cellHeight

                        Rectangle {
                            id: tileFrame
                            anchors.fill: parent
                            anchors.margins: 5
                            radius: Theme.radiusSmall
                            color: cellMa.containsMouse ? Theme.surfaceHi : Theme.card
                            border.width: 1
                            border.color: cellMa.containsMouse && !cell.current ? Qt.alpha(Theme.accent, 0.55) : Theme.border
                            scale: cell.current ? 1.02 : 1.0
                            clip: true

                            Behavior on scale {
                                NumberAnimation {
                                    duration: Theme.animFast
                                    easing.type: Easing.OutCubic
                                }
                            }
                            Behavior on border.color {
                                ColorAnimation {
                                    duration: Theme.animFast
                                }
                            }

                            Image {
                                anchors.fill: parent
                                anchors.margins: 2
                                source: cell.modelData.source
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: true
                                sourceSize.width: 320
                                sourceSize.height: 200
                                opacity: status === Image.Ready ? 0.96 : 0

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: Theme.anim
                                    }
                                }
                            }

                            // Dim bottom bar for tile filename
                            Rectangle {
                                visible: cell.current || cellMa.containsMouse || !root.isShowcase
                                anchors {
                                    left: parent.left
                                    right: parent.right
                                    bottom: parent.bottom
                                    margins: 2
                                }
                                height: 20
                                radius: Math.max(2, Theme.radiusSmall - 2)
                                color: Qt.rgba(0, 0, 0, 0.6)

                                Txt {
                                    anchors {
                                        fill: parent
                                        leftMargin: 6
                                        rightMargin: 6
                                    }
                                    text: cell.modelData.isDefault ? "Default" : cell.modelData.title
                                    color: "#ffffff"
                                    font.pixelSize: Theme.fontSmall - 1
                                    elide: Text.ElideMiddle
                                    verticalAlignment: Text.AlignVCenter
                                    horizontalAlignment: Text.AlignHCenter
                                }
                            }

                            // Active checkmark badge
                            Rectangle {
                                visible: cell.activeWall
                                anchors {
                                    top: parent.top
                                    right: parent.right
                                    margins: 6
                                }
                                width: 20
                                height: 20
                                radius: 10
                                color: Theme.accent

                                Glyph {
                                    anchors.centerIn: parent
                                    text: Icons.check
                                    color: Theme.onAccent
                                    font.pixelSize: Theme.fontSmall - 1
                                }
                            }
                        }

                        MouseArea {
                            id: cellMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (cell.current) {
                                    root.applyEntry(cell.modelData);
                                } else {
                                    root.selectIndex(cell.index);
                                    root.focusSearch();
                                }
                            }
                            onDoubleClicked: root.applyEntry(cell.modelData)
                        }
                    }
                }

                // Empty state (filter miss or empty folder)
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 4
                    visible: root.filteredEntries.length === 0

                    Glyph {
                        text: Icons.image
                        color: Theme.subtext
                        font.pixelSize: 28
                        Layout.alignment: Qt.AlignHCenter
                    }
                    Txt {
                        text: root.query.trim().length > 0 ? "No matching wallpapers" : "No pictures in this folder"
                        font.bold: true
                        Layout.alignment: Qt.AlignHCenter
                    }
                    Txt {
                        text: root.query.trim().length > 0 ? "Press Esc to clear the filter" : "Set the folder in Settings ▸ Wallpaper"
                        color: Theme.subtext
                        font.pixelSize: Theme.fontSmall
                        Layout.alignment: Qt.AlignHCenter
                    }
                }
            }

            // ───── footer ─────
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Txt {
                    Layout.fillWidth: true
                    text: root.isShowcase
                        ? "←/→ or ↑/↓ move · Enter apply · Ctrl+R random · Ctrl+L grid · Esc close"
                        : "Arrows move · Enter apply · Ctrl+R random · Ctrl+L showcase · Esc close"
                    color: Theme.subtext
                    font.pixelSize: Theme.fontSmall
                    elide: Text.ElideRight
                }

                ActionButton {
                    label: "Random"
                    glyph: Icons.shuffle
                    onClicked: root.pickRandom()
                }

                ActionButton {
                    label: "Apply"
                    glyph: Icons.check
                    primary: true
                    enabled: root.selectedEntry !== null
                    onClicked: root.applySelected()
                }
            }
        }
    }
}
