import QtQuick
import qs.config
import qs.components

// The desktop clock face. Three layouts, each sized from its own content so the
// draggable widget hugs it exactly:
//   horizontal — classic digital: time over date
//   vertical   — Android-style stacked clock: weekday, date, then the time
//   cookie     — Material You analog cookie face with the date under it
Item {
    id: root

    property string style: "horizontal" // horizontal | vertical | cookie
    property bool showTime: true
    property bool showDate: true
    property string timeText: ""
    property string dateText: ""
    property string weekdayText: ""
    property string shortDateText: ""
    property date nowDate: new Date()
    property color timeColor: "#ffffff"
    property color dateColor: "#ffffff"
    property color haloColor: "transparent"
    property color faceColor: Theme.accent
    property color faceInk: Theme.onAccent
    property bool alignLeft: true
    property real scale: 1

    readonly property int textAlign: alignLeft ? Text.AlignLeft : Text.AlignRight
    readonly property real cookieSize: Math.round(168 * scale)
    readonly property real hourAngle: ((nowDate.getHours() % 12) + nowDate.getMinutes() / 60) * 30
    readonly property real minuteAngle: nowDate.getMinutes() * 6

    implicitWidth: style === "cookie" ? cookieSize : Math.round(360 * scale)
    implicitHeight: {
        if (style === "cookie")
            return cookieColumn.implicitHeight;
        if (style === "vertical")
            return verticalFace.implicitHeight;
        return horizontalFace.implicitHeight;
    }
    width: implicitWidth
    height: implicitHeight

    // ── horizontal ───────────────────────────────────────────────
    Column {
        id: horizontalFace

        visible: root.style !== "vertical" && root.style !== "cookie"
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

    // ── vertical (Android stacked) ───────────────────────────────
    Column {
        id: verticalFace

        visible: root.style === "vertical"
        width: root.width
        spacing: -Math.round(2 * root.scale)

        Txt {
            visible: root.showDate
            width: parent.width
            text: root.weekdayText.toUpperCase()
            color: root.dateColor
            font.pixelSize: Math.round(12 * root.scale)
            font.letterSpacing: Math.round(2 * root.scale)
            font.weight: Font.DemiBold
            style: Text.Outline
            styleColor: root.haloColor
            horizontalAlignment: root.textAlign
        }

        Txt {
            visible: root.showDate
            width: parent.width
            text: root.shortDateText
            color: root.dateColor
            font.pixelSize: Math.round(21 * root.scale)
            style: Text.Outline
            styleColor: root.haloColor
            horizontalAlignment: root.textAlign
        }

        Txt {
            visible: root.showTime
            width: parent.width
            text: root.timeText
            color: root.timeColor
            font.pixelSize: Math.round(54 * root.scale)
            font.bold: true
            font.letterSpacing: -Math.round(1 * root.scale)
            style: Text.Outline
            styleColor: root.haloColor
            horizontalAlignment: root.textAlign
        }
    }

    // ── cookie (Material You analog) ─────────────────────────────
    Column {
        id: cookieColumn

        visible: root.style === "cookie"
        width: root.cookieSize
        x: Math.round((root.width - width) / 2)
        spacing: Math.round(4 * root.scale)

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
                width: Math.max(3, Math.round(5 * root.scale))
                height: Math.round(root.cookieSize * 0.20)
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
                width: Math.max(2, Math.round(3 * root.scale))
                height: Math.round(root.cookieSize * 0.30)
                radius: width / 2
                color: root.faceInk
                x: Math.round((root.cookieSize - width) / 2)
                y: Math.round(root.cookieSize / 2 - height)
                transformOrigin: Item.Bottom
                rotation: root.minuteAngle
                antialiasing: true
            }

            // Centre pin
            Rectangle {
                width: Math.round(10 * root.scale)
                height: width
                radius: width / 2
                color: root.faceInk
                x: Math.round((root.cookieSize - width) / 2)
                y: Math.round((root.cookieSize - height) / 2)
                antialiasing: true
            }
        }

        Txt {
            visible: root.showDate
            width: parent.width
            text: root.shortDateText !== "" ? root.shortDateText : root.dateText
            color: root.dateColor
            font.pixelSize: Math.round(14 * root.scale)
            style: Text.Outline
            styleColor: root.haloColor
            horizontalAlignment: Text.AlignHCenter
        }
    }

    Connections {
        target: root
        function onFaceColorChanged() {
            cookieCanvas.requestPaint();
        }
    }

    // A scalloped disc: twelve lobes around a filled centre. Drawing the union
    // of circles is cheap, stays crisp at any scale, and reads as the Material
    // cookie silhouette without porting the shape library.
    function paintCookie(canvas) {
        const ctx = canvas.getContext("2d");
        ctx.clearRect(0, 0, canvas.width, canvas.height);

        const w = canvas.width;
        const c = w / 2;
        const lobes = 12;
        const ring = w * 0.335;
        const lobe = w * 0.155;

        ctx.fillStyle = String(faceColor);
        for (let i = 0; i < lobes; ++i) {
            const a = (i / lobes) * Math.PI * 2 - Math.PI / 2;
            ctx.beginPath();
            ctx.arc(c + Math.cos(a) * ring, c + Math.sin(a) * ring, lobe, 0, Math.PI * 2);
            ctx.fill();
        }
        ctx.beginPath();
        ctx.arc(c, c, w * 0.315, 0, Math.PI * 2);
        ctx.fill();
    }
}
