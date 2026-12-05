import QtQuick
import qs.config
import qs.components

// The desktop clock face. Three layouts, each sized from its own content so the
// draggable widget hugs it exactly:
//   horizontal — classic digital: time over date
//   vertical   — the Pixel clock: four oversized digits in a 2×2 block
//   cookie     — Material You scalloped face with hands and a date chip
Item {
    id: root

    property string style: "horizontal" // horizontal | vertical | cookie
    property bool showTime: true
    property bool showDate: true
    property bool showSeconds: false
    property string timeText: ""
    property string dateText: ""
    property string shortDateText: ""
    property string digitsText: ""
    property date nowDate: new Date()
    property color timeColor: "#ffffff"
    property color dateColor: "#ffffff"
    property color haloColor: "transparent"
    property color faceColor: Theme.accent
    property color faceInk: Theme.onAccent
    property bool alignLeft: true
    property real scale: 1

    readonly property bool isVertical: style === "vertical"
    readonly property bool isCookie: style === "cookie"
    readonly property int textAlign: alignLeft ? Text.AlignLeft : Text.AlignRight
    readonly property real cookieSize: Math.round(178 * scale)

    // Pixel face geometry: four glyph tiles that deliberately overlap, soft
    // digits at the outer corners and full-strength digits on the anti-diagonal.
    readonly property real pixelW: Math.round(276 * scale)
    readonly property real pixelH: Math.round(252 * scale)
    readonly property real pixelTileW: pixelW * 0.66
    readonly property real pixelTileH: pixelH * 0.66
    readonly property real pixelGlyph: pixelH * 0.66
    readonly property real pixelX1: pixelW * 0.30
    readonly property real pixelY1: pixelH * -0.04
    readonly property real pixelY2: pixelH * 0.42
    // The glyph tiles end at 96% of pixelW, so this is the width the digits
    // actually occupy. The widget and the date row use it so both centre on
    // the same axis as the visible 2×2 block.
    readonly property real pixelSpanW: pixelX1 + pixelTileW
    readonly property string pixelDigits: digitsText.length >= 4 ? digitsText : ("0000" + digitsText).slice(-4)

    readonly property real hourAngle: ((nowDate.getHours() % 12) + nowDate.getMinutes() / 60) * 30
    readonly property real minuteAngle: nowDate.getMinutes() * 6
    readonly property real secondAngle: nowDate.getSeconds() * 6

    implicitWidth: isCookie ? cookieSize : (isVertical ? pixelSpanW : Math.round(360 * scale))
    implicitHeight: {
        if (isCookie)
            return cookieColumn.implicitHeight;
        if (isVertical)
            return verticalFace.implicitHeight;
        return horizontalFace.implicitHeight;
    }
    width: implicitWidth
    height: implicitHeight

    // ── horizontal ───────────────────────────────────────────────
    Column {
        id: horizontalFace

        visible: !root.isVertical && !root.isCookie
        width: root.width
        spacing: -Math.round(4 * root.scale)

        Txt {
            visible: root.showTime
            width: parent.width
            text: root.timeText
            color: root.timeColor
            font.pixelSize: Math.round(64 * root.scale)
            font.bold: true
            style: Text.Outline
            styleColor: root.haloColor
            horizontalAlignment: root.textAlign
        }

        Txt {
            visible: root.showDate
            width: parent.width
            text: root.dateText
            color: root.dateColor
            font.pixelSize: Math.round(15 * root.scale)
            style: Text.Outline
            styleColor: root.haloColor
            horizontalAlignment: root.textAlign
        }
    }

    // ── vertical (Pixel 2×2) ─────────────────────────────────────
    Column {
        id: verticalFace

        visible: root.isVertical
        width: root.pixelSpanW
        spacing: Math.round(2 * root.scale)

        Item {
            id: pixelStage

            visible: root.showTime
            width: root.pixelSpanW
            height: root.pixelH

            Repeater {
                model: [
                    {
                        glyph: root.pixelDigits.charAt(0),
                        x: 0,
                        y: root.pixelY1,
                        soft: true
                    },
                    {
                        glyph: root.pixelDigits.charAt(1),
                        x: root.pixelX1,
                        y: root.pixelY1,
                        soft: false
                    },
                    {
                        glyph: root.pixelDigits.charAt(2),
                        x: 0,
                        y: root.pixelY2,
                        soft: false
                    },
                    {
                        glyph: root.pixelDigits.charAt(3),
                        x: root.pixelX1,
                        y: root.pixelY2,
                        soft: true
                    }
                ]

                Txt {
                    required property var modelData

                    x: modelData.x
                    y: modelData.y
                    width: root.pixelTileW
                    height: root.pixelTileH
                    text: modelData.glyph
                    color: modelData.soft ? Qt.alpha(root.timeColor, 0.42) : root.timeColor
                    font.pixelSize: Math.round(root.pixelGlyph)
                    font.bold: true
                    font.letterSpacing: -Math.round(4 * root.scale)
                    style: Text.Outline
                    styleColor: root.haloColor
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }

        Txt {
            visible: root.showDate
            width: root.pixelSpanW
            text: root.dateText !== "" ? root.dateText : root.shortDateText
            color: root.dateColor
            font.pixelSize: Math.round(16 * root.scale)
            font.weight: Font.DemiBold
            style: Text.Outline
            styleColor: root.haloColor
            horizontalAlignment: Text.AlignHCenter
        }
    }

    // ── cookie (Material You analog) ─────────────────────────────
    Column {
        id: cookieColumn

        visible: root.isCookie
        width: root.cookieSize
        x: Math.round((root.width - width) / 2)
        spacing: Math.round(6 * root.scale)

        Item {
            id: cookieFace

            visible: root.showTime
            width: root.cookieSize
            height: root.cookieSize

            Canvas {
                id: cookieCanvas

                anchors.fill: parent
                onPaint: root.paintCookie(cookieCanvas)
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
            }

            // Hour hand
            Rectangle {
                width: Math.max(4, Math.round(7 * root.scale))
                height: Math.round(root.cookieSize * 0.21)
                radius: width / 2
                color: root.faceInk
                x: Math.round((root.cookieSize - width) / 2)
                y: Math.round(root.cookieSize / 2 - height)
                transformOrigin: Item.Bottom
                rotation: root.hourAngle
                antialiasing: true
            }

            // Minute hand
            Rectangle {
                width: Math.max(3, Math.round(5 * root.scale))
                height: Math.round(root.cookieSize * 0.31)
                radius: width / 2
                color: root.faceInk
                x: Math.round((root.cookieSize - width) / 2)
                y: Math.round(root.cookieSize / 2 - height)
                transformOrigin: Item.Bottom
                rotation: root.minuteAngle
                antialiasing: true
            }

            // Second hand
            Rectangle {
                visible: root.showSeconds
                width: Math.max(1, Math.round(2 * root.scale))
                height: Math.round(root.cookieSize * 0.34)
                radius: width / 2
                color: root.faceInk
                opacity: 0.55
                x: Math.round((root.cookieSize - width) / 2)
                y: Math.round(root.cookieSize / 2 - height)
                transformOrigin: Item.Bottom
                rotation: root.secondAngle
                antialiasing: true
            }

            // Centre pin
            Rectangle {
                width: Math.round(11 * root.scale)
                height: width
                radius: width / 2
                color: root.faceInk
                x: Math.round((root.cookieSize - width) / 2)
                y: Math.round((root.cookieSize - height) / 2)
                antialiasing: true
            }
        }

        Rectangle {
            visible: root.showDate
            anchors.horizontalCenter: parent.horizontalCenter
            width: dateLabel.implicitWidth + Math.round(22 * root.scale)
            height: dateLabel.implicitHeight + Math.round(8 * root.scale)
            radius: height / 2
            color: Qt.alpha(root.faceColor, 0.92)
            border.width: 1
            border.color: Qt.alpha(root.faceInk, 0.12)

            Txt {
                id: dateLabel

                anchors.centerIn: parent
                text: root.shortDateText !== "" ? root.shortDateText : root.dateText
                color: root.faceInk
                font.pixelSize: Math.round(13 * root.scale)
                font.weight: Font.DemiBold
            }
        }
    }

    Connections {
        target: root
        function onFaceColorChanged() {
            cookieCanvas.requestPaint();
        }
    }

    // A rounded 12-point star: alternating outer/inner points smoothed with
    // quadratic curves through their midpoints. That is the Material "cookie"
    // silhouette — gentle lobes, not a flower of separate circles.
    function paintCookie(canvas) {
        const w = canvas.width;
        if (w <= 0)
            return;

        const ctx = canvas.getContext("2d");
        ctx.clearRect(0, 0, w, canvas.height);

        const c = w / 2;
        const points = 12;
        const outer = w * 0.465;
        const inner = outer * 0.80;
        const pts = [];

        for (let i = 0; i < points * 2; ++i) {
            const r = (i % 2 === 0) ? outer : inner;
            const a = (i / (points * 2)) * Math.PI * 2 - Math.PI / 2 + Math.PI / 12;
            pts.push({
                x: c + Math.cos(a) * r,
                y: c + Math.sin(a) * r
            });
        }

        function midpoint(p, q) {
            return {
                x: (p.x + q.x) / 2,
                y: (p.y + q.y) / 2
            };
        }

        const start = midpoint(pts[pts.length - 1], pts[0]);
        ctx.beginPath();
        ctx.moveTo(start.x, start.y);
        for (let i = 0; i < pts.length; ++i) {
            const p = pts[i];
            const m = midpoint(p, pts[(i + 1) % pts.length]);
            ctx.quadraticCurveTo(p.x, p.y, m.x, m.y);
        }
        ctx.closePath();

        ctx.fillStyle = String(root.faceColor);
        ctx.fill();
    }
}
