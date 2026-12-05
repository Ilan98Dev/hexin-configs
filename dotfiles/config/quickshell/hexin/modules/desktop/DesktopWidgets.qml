import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.components

// Desktop widgets: clock, system readings, now playing and battery.
//
// Every widget is an independent draggable block (DesktopWidget.qml), like the
// widget canvas in Ryoku. Positions are remembered per monitor in
// Config.desktop.layout, so moving a widget survives restarts and reloads.
//
// The surface is a full-screen layer on WlrLayer.Bottom (above the wallpaper,
// below normal windows). It accepts pointer input across the output so widgets
// can be dragged; normal windows and the bar sit on higher layers and still
// receive input first.
Variants {
    model: Quickshell.screens

    PanelWindow {
        id: win

        required property var modelData

        readonly property real scale: Math.max(0.6, Config.desktop.scale)
        readonly property int edge: 32
        readonly property int gap: Math.round(12 * scale)
        readonly property string screenKey: modelData ? (modelData.name || "") : ""
        readonly property var widgetIds: ["clock", "stats", "media", "battery"]
        readonly property bool draggingAny: (clockWidget && clockWidget.dragging) || (statsWidget && statsWidget.dragging) || (mediaWidget && mediaWidget.dragging) || (batteryWidget && batteryWidget.dragging)
        // The clock text hugs the nearest edge: left half = left aligned,
        // right half = right aligned.
        readonly property bool clockAlignLeft: clockWidget && clockWidget.width > 0 ? (clockWidget.x + clockWidget.width / 2 < win.width / 2) : false

        screen: modelData
        visible: Config.desktop.enabled
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        focusable: false

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "qs-desktop-widgets"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        SystemClock {
            id: clock
            precision: Config.desktop.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes
        }

        readonly property string timeText: Qt.formatDateTime(clock.date, Config.desktop.clock24h ? (Config.desktop.clockSeconds ? "HH:mm:ss" : "HH:mm") : (Config.desktop.clockSeconds ? "h:mm:ss AP" : "h:mm AP"))
        readonly property string dateText: Qt.formatDateTime(clock.date, "dddd d MMMM")
        readonly property string shortDateText: Qt.formatDateTime(clock.date, "d MMM")
        // Four glyphs for the Pixel face, zero-padded so 3:28 AM reads 0328.
        readonly property string digitsText: Qt.formatDateTime(clock.date, Config.desktop.clock24h ? "HHmm" : "hhmm")

        // ── wallpaper-aware clock colour ──────────────────────────────
        // The clock sits straight on the wallpaper, so pick black or white
        // from the actual pixels behind it instead of assuming a dark theme.
        readonly property string wallpaperSource: {
            if (Config.wallpaper.type === "default")
                return Config.defaultWallpaper.toString();
            if (Config.wallpaper.type === "image" && Config.wallpaper.image) {
                const p = String(Config.wallpaper.image);
                return p.indexOf("://") >= 0 ? p : "file://" + p;
            }
            return "";
        }
        property bool clockOnLight: Theme.luminance(Theme.base) > 0.55
        readonly property color clockColor: clockOnLight ? "#101014" : "#ffffff"
        readonly property color clockHalo: clockOnLight ? Qt.alpha("#ffffff", 0.65) : Qt.alpha("#000000", 0.5)
        readonly property color dateColor: clockOnLight ? Qt.alpha("#101014", 0.85) : Qt.alpha("#ffffff", 0.82)

        function srgb(c) {
            c /= 255;
            return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);
        }

        function requestSample() {
            sampleTimer.restart();
        }

        // Average the wallpaper pixels behind the clock text. The image is
        // cropped the same way Wallpaper.qml draws it (PreserveAspectCrop) and
        // the theme's dim scrim is composited in before measuring.
        function paintSample(canvas) {
            const img = wallpaperImage;
            if (!clockWidget.visible || img.status !== Image.Ready || img.implicitWidth <= 0 || img.implicitHeight <= 0)
                return;

            const screenW = win.width;
            const screenH = win.height;
            if (screenW <= 0 || screenH <= 0)
                return;

            const s = Math.max(screenW / img.implicitWidth, screenH / img.implicitHeight);
            const drawW = img.implicitWidth * s;
            const drawH = img.implicitHeight * s;
            const offX = (screenW - drawW) / 2;
            const offY = (screenH - drawH) / 2;

            // Only sample the side of the clock box the text actually uses.
            const wx = clockWidget.x;
            const wy = clockWidget.y;
            const ww = Math.max(1, clockWidget.width);
            const wh = Math.max(1, clockWidget.height);
            const rx = win.clockAlignLeft ? wx : wx + ww * 0.3;
            const rw = Math.max(1, ww * 0.7);
            const ry = wy;
            const rh = wh;

            let ix = (rx - offX) / s;
            let iy = (ry - offY) / s;
            let iw = rw / s;
            let ih = rh / s;
            ix = Math.max(0, Math.min(img.implicitWidth - 1, ix));
            iy = Math.max(0, Math.min(img.implicitHeight - 1, iy));
            iw = Math.min(img.implicitWidth - ix, Math.max(1, iw));
            ih = Math.min(img.implicitHeight - iy, Math.max(1, ih));

            const ctx = canvas.getContext("2d");
            ctx.clearRect(0, 0, 8, 8);
            ctx.imageSmoothingEnabled = true;
            ctx.drawImage(img, ix, iy, iw, ih, 0, 0, 8, 8);
            const data = ctx.getImageData(0, 0, 8, 8).data;

            // Wallpaper.qml paints rgba(0.05, 0.04, 0.09, dim) over the picture.
            const dim = Math.max(0, Math.min(0.8, Config.wallpaper.dim));
            const sr = 13, sg = 10, sb = 23;
            let lum = 0;
            let n = 0;
            for (let i = 0; i < data.length; i += 4) {
                if (data[i + 3] < 8)
                    continue;
                const r = data[i] * (1 - dim) + sr * dim;
                const g = data[i + 1] * (1 - dim) + sg * dim;
                const b = data[i + 2] * (1 - dim) + sb * dim;
                lum += 0.2126 * srgb(r) + 0.7152 * srgb(g) + 0.0722 * srgb(b);
                n++;
            }
            if (n === 0)
                return;
            // WCAG crossover: black text wins above ~0.18 relative luminance.
            win.clockOnLight = lum / n > 0.18;
        }

        onWallpaperSourceChanged: {
            clockOnLight = Theme.luminance(Theme.base) > 0.55;
            requestSample();
        }
        onWidthChanged: {
            requestSample();
            Qt.callLater(applyLayout);
        }
        onHeightChanged: {
            requestSample();
            Qt.callLater(applyLayout);
        }
        onScaleChanged: Qt.callLater(applyLayout)

        Connections {
            target: Config.wallpaper
            function onDimChanged() {
                win.requestSample();
            }
        }

        Connections {
            target: Config.desktop
            function onLayoutChanged() {
                Qt.callLater(win.applyLayout);
            }
        }

        Connections {
            target: clockWidget
            function onXChanged() {
                win.requestSample();
            }
            function onYChanged() {
                win.requestSample();
            }
            function onWidthChanged() {
                win.requestSample();
            }
            function onHeightChanged() {
                win.requestSample();
            }
            function onVisibleChanged() {
                win.requestSample();
            }
        }

        Image {
            id: wallpaperImage
            source: win.wallpaperSource
            asynchronous: true
            cache: true
            visible: false
            onStatusChanged: if (status === Image.Ready) win.requestSample()
        }

        Canvas {
            id: sampler
            width: 8
            height: 8
            x: 0
            y: 0
            opacity: 0.01
            onPaint: win.paintSample(sampler)
        }

        Timer {
            id: sampleTimer
            interval: 120
            onTriggered: sampler.requestPaint()
        }

        // ── saved layout ─────────────────────────────────────────────
        // Config.desktop.layout holds { screenName: { widgetId: {x,y} } }.
        // Widgets without an entry start in the bottom-right stack.
        property bool applyingLayout: false

        property bool menuOpen: false
        property string menuWidgetId: ""
        property real menuX: 0
        property real menuY: 0

        readonly property real menuScale: {
            switch (menuWidgetId) {
            case "clock":
                return Config.desktop.clockScale;
            case "stats":
                return Config.desktop.statsScale;
            case "media":
                return Config.desktop.mediaScale;
            case "battery":
                return Config.desktop.batteryScale;
            }
            return 1.0;
        }

        readonly property string menuTitle: {
            switch (menuWidgetId) {
            case "clock":
                return "Clock";
            case "stats":
                return "System readings";
            case "media":
                return "Now playing";
            case "battery":
                return "Battery";
            }
            return "Widget";
        }

        function widgetItems() {
            return [clockWidget, statsWidget, mediaWidget, batteryWidget];
        }

        function parseLayout() {
            try {
                const parsed = JSON.parse(Config.desktop.layout || "{}");
                return (parsed && typeof parsed === "object") ? parsed : {};
            } catch (e) {
                return {};
            }
        }

        function clamp(value, low, high) {
            return Math.max(low, Math.min(high, value));
        }

        function openMenu(id, x, y) {
            menuWidgetId = id;
            menuX = x;
            menuY = y;
            menuOpen = true;
        }

        function closeMenu() {
            menuOpen = false;
        }

        function setScaleFor(id, value) {
            switch (id) {
            case "clock":
                Config.desktop.clockScale = value;
                break;
            case "stats":
                Config.desktop.statsScale = value;
                break;
            case "media":
                Config.desktop.mediaScale = value;
                break;
            case "battery":
                Config.desktop.batteryScale = value;
                break;
            }
        }

        function hideWidget(id) {
            switch (id) {
            case "clock":
                Config.desktop.showClock = false;
                Config.desktop.showDate = false;
                break;
            case "stats":
                Config.desktop.showStats = false;
                break;
            case "media":
                Config.desktop.showMedia = false;
                break;
            case "battery":
                Config.desktop.showBattery = false;
                break;
            }
            closeMenu();
        }

        function resetWidgetPosition(id) {
            const all = parseLayout();
            const perScreen = all[win.screenKey];
            if (perScreen && typeof perScreen === "object") {
                delete perScreen[id];
                all[win.screenKey] = perScreen;
                Config.desktop.layout = JSON.stringify(all);
            }
            closeMenu();
        }

        function applyLayout() {
            if (applyingLayout || win.width <= 0 || win.height <= 0)
                return;
            if (clockWidget.dragging || statsWidget.dragging || mediaWidget.dragging || batteryWidget.dragging)
                return;

            applyingLayout = true;

            const items = widgetItems();
            const ids = widgetIds;
            const all = parseLayout();
            const perScreen = (all[win.screenKey] && typeof all[win.screenKey] === "object") ? all[win.screenKey] : {};

            // Unplaced widgets stack in the bottom-right corner, except the
            // music widget which defaults to the bottom-centre.
            const placed = id => {
                const pos = perScreen[id];
                return !!(pos && Number.isFinite(pos.x) && Number.isFinite(pos.y));
            };

            let total = 0;
            let first = true;
            for (let i = 0; i < items.length; ++i) {
                if (!items[i].visible || placed(ids[i]) || ids[i] === "media")
                    continue;
                total += items[i].height;
                if (!first)
                    total += gap;
                first = false;
            }

            let slotY = Math.max(edge, win.height - edge - total);
            for (let i = 0; i < items.length; ++i) {
                const item = items[i];
                if (!item.visible)
                    continue;

                const pos = perScreen[ids[i]];
                const hasPos = placed(ids[i]);
                let x;
                let y;

                if (hasPos) {
                    x = pos.x;
                    y = pos.y;
                } else if (ids[i] === "media") {
                    x = (win.width - item.width) / 2;
                    y = win.height - edge - item.height;
                } else {
                    x = win.width - edge - item.width;
                    y = slotY;
                    slotY += item.height + gap;
                }

                item.x = clamp(x, 4, Math.max(4, win.width - item.width - 4));
                item.y = clamp(y, 4, Math.max(4, win.height - item.height - 4));
            }

            applyingLayout = false;
        }

        function saveLayout() {
            if (win.width <= 0)
                return;

            const items = widgetItems();
            const ids = widgetIds;
            const all = parseLayout();
            const perScreen = {};

            for (let i = 0; i < items.length; ++i) {
                if (!items[i].visible)
                    continue;
                perScreen[ids[i]] = {
                    x: Math.round(items[i].x),
                    y: Math.round(items[i].y)
                };
            }

            all[win.screenKey] = perScreen;
            Config.desktop.layout = JSON.stringify(all);
        }

        Component.onCompleted: Qt.callLater(applyLayout)

        // ── snap grid ────────────────────────────────────────────────
        Item {
            id: grid
            anchors.fill: parent
            visible: opacity > 0
            opacity: (win.draggingAny && Config.desktop.snapToGrid) ? 1 : 0
            z: 0

            readonly property real step: Math.max(8, Config.desktop.gridSize)

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.animFast
                }
            }

            Repeater {
                model: Math.max(1, Math.ceil(win.width / grid.step))

                Rectangle {
                    x: index * grid.step
                    y: 0
                    width: 1
                    height: win.height
                    color: Qt.alpha(Theme.accent, 0.30)
                }
            }

            Repeater {
                model: Math.max(1, Math.ceil(win.height / grid.step))

                Rectangle {
                    x: 0
                    y: index * grid.step
                    width: win.width
                    height: 1
                    color: Qt.alpha(Theme.accent, 0.30)
                }
            }
        }

        // ── clock ────────────────────────────────────────────────────
        DesktopWidget {
            id: clockWidget
            widgetId: "clock"
            visible: Config.desktop.showClock || Config.desktop.showDate
            snapToGrid: Config.desktop.snapToGrid
            gridSize: Config.desktop.gridSize
            onWidthChanged: Qt.callLater(win.applyLayout)
            onHeightChanged: Qt.callLater(win.applyLayout)
            onVisibleChanged: Qt.callLater(win.applyLayout)
            onMoved: (id, x, y) => win.saveLayout()
            onContextRequested: (id, x, y) => win.openMenu(id, x, y)

            ScaledContent {
                factor: Config.desktop.clockScale

                ClockFace {
                    style: Config.desktop.clockStyle
                    showTime: Config.desktop.showClock
                    showDate: Config.desktop.showDate
                    showSeconds: Config.desktop.clockSeconds
                    timeText: win.timeText
                    dateText: win.dateText
                    shortDateText: win.shortDateText
                    digitsText: win.digitsText
                    nowDate: clock.date
                    timeColor: win.clockColor
                    dateColor: win.dateColor
                    haloColor: win.clockHalo
                    faceColor: Theme.accent
                    faceInk: Theme.onAccent
                    alignLeft: win.clockAlignLeft
                    scale: win.scale
                }
            }
        }

        // ── system readings ──────────────────────────────────────────
        DesktopWidget {
            id: statsWidget
            widgetId: "stats"
            visible: Config.desktop.showStats
            snapToGrid: Config.desktop.snapToGrid
            gridSize: Config.desktop.gridSize
            onWidthChanged: Qt.callLater(win.applyLayout)
            onHeightChanged: Qt.callLater(win.applyLayout)
            onVisibleChanged: Qt.callLater(win.applyLayout)
            onMoved: (id, x, y) => win.saveLayout()
            onContextRequested: (id, x, y) => win.openMenu(id, x, y)

            ScaledContent {
                factor: Config.desktop.statsScale

                Card {
                    width: Math.round(260 * win.scale)
                    strong: true
                    spacing: 6

                    Meter {
                        Layout.fillWidth: true
                        glyph: Icons.cpu
                        label: "CPU"
                        value: SysStats.cpu
                        barColor: Theme.accent
                        valueText: Math.round(SysStats.cpu * 100) + "%"
                    }
                    Meter {
                        Layout.fillWidth: true
                        glyph: Icons.ram
                        label: "RAM"
                        value: SysStats.mem
                        barColor: Theme.green
                        valueText: Math.round(SysStats.mem * 100) + "%"
                    }
                    Meter {
                        Layout.fillWidth: true
                        glyph: Icons.disk
                        label: "Disk"
                        value: SysStats.disk
                        barColor: Theme.yellow
                        valueText: Math.round(SysStats.disk * 100) + "%"
                    }
                }
            }
        }

        // ── now playing ──────────────────────────────────────────────
        DesktopWidget {
            id: mediaWidget
            widgetId: "media"
            visible: Config.desktop.showMedia
            snapToGrid: Config.desktop.snapToGrid
            gridSize: Config.desktop.gridSize
            onWidthChanged: Qt.callLater(win.applyLayout)
            onHeightChanged: Qt.callLater(win.applyLayout)
            onVisibleChanged: Qt.callLater(win.applyLayout)
            onMoved: (id, x, y) => win.saveLayout()
            onContextRequested: (id, x, y) => win.openMenu(id, x, y)

            ScaledContent {
                factor: Config.desktop.mediaScale

                Card {
                    width: Math.round(260 * win.scale)
                    strong: true
                    spacing: 4

                    CavaBars {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Math.round(36 * win.scale)
                        barCount: Cava.barCount
                        levels: Cava.levels
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Glyph {
                            text: !Media.player ? Icons.music : (Media.playing ? Icons.pause : Icons.play)
                            color: Media.player ? Theme.accent : Theme.subtext
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Txt {
                                text: Media.title !== "" ? Media.title : "Nothing playing"
                                color: Media.title !== "" ? Theme.text : Theme.subtext
                                font.bold: true
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Txt {
                                visible: Media.artist !== ""
                                text: Media.artist
                                color: Theme.subtext
                                font.pixelSize: Theme.fontSmall
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                    }
                }
            }
        }

        // ── battery ──────────────────────────────────────────────────
        DesktopWidget {
            id: batteryWidget
            widgetId: "battery"
            visible: Config.desktop.showBattery && Power.present
            snapToGrid: Config.desktop.snapToGrid
            gridSize: Config.desktop.gridSize
            onWidthChanged: Qt.callLater(win.applyLayout)
            onHeightChanged: Qt.callLater(win.applyLayout)
            onVisibleChanged: Qt.callLater(win.applyLayout)
            onMoved: (id, x, y) => win.saveLayout()
            onContextRequested: (id, x, y) => win.openMenu(id, x, y)

            ScaledContent {
                factor: Config.desktop.batteryScale

                Card {
                    width: Math.round(220 * win.scale)
                    strong: true
                    spacing: 2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Glyph {
                            text: Power.icon
                            color: Power.color
                        }
                        Txt {
                            text: "Battery"
                            Layout.fillWidth: true
                        }
                        Txt {
                            text: Power.percent + "%"
                            color: Power.color
                            font.bold: true
                        }
                    }
                    Txt {
                        visible: Power.eta !== ""
                        text: Power.eta
                        color: Theme.subtext
                        font.pixelSize: Theme.fontSmall
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignRight
                    }
                }
            }
        }

        // ── right-click menu ─────────────────────────────────────────
        MouseArea {
            anchors.fill: parent
            visible: win.menuOpen
            enabled: win.menuOpen
            acceptedButtons: Qt.AllButtons
            z: 900
            onClicked: win.closeMenu()
        }

        WidgetMenu {
            id: widgetMenu
            visible: win.menuOpen
            z: 901
            widgetId: win.menuWidgetId
            title: win.menuTitle
            clockWidget: win.menuWidgetId === "clock"
            clockStyle: Config.desktop.clockStyle
            scaleValue: win.menuScale
            snapToGrid: Config.desktop.snapToGrid

            x: Math.max(8, Math.min(win.menuX, win.width - width - 8))
            y: Math.max(8, Math.min(win.menuY, win.height - height - 8))

            onStyleSelected: style => Config.desktop.clockStyle = style
            onScaleSelected: value => win.setScaleFor(win.menuWidgetId, value)
            onResetPosition: win.resetWidgetPosition(win.menuWidgetId)
            onHideWidget: win.hideWidget(win.menuWidgetId)
        }
    }
}
