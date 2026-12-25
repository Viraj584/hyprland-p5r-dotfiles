import QtQuick
import P5R 1.0
import "../Widgets" as Wid

// #2: Persona 5 Royal Slanted Battle-Gauge Volume/Brightness OSD + Jagged Manga Speech-Bubble Notifications
QtObject {
    id: osdRoot

    // ═══════════════ SLANTED BATTLE-GAUGE VOLUME / BRIGHTNESS OSD ═══════════════
    property LayerWindow gaugeWin: LayerWindow {
        layer: 3 // OVERLAY
        namespaceName: "p5r-phantom-osd"
        anchorBottom: true
        marginBottom: 42
        implicitWidth: 380
        implicitHeight: 92
        exclusiveZone: -1
        keyboardInteractivity: 0
        inputPassThrough: true
        visible: false

        property string kind: "volume"
        property int val: 50
        property bool muted: false
        property real animVal: 50
        Behavior on animVal { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        onAnimValChanged: gaugeBar.requestPaint()

        function show(k, v, m) {
            kind = k
            val = v
            muted = m
            animVal = Math.min(100, v)
            visible = true
            gaugeHide.restart()
            gaugeBar.requestPaint()
        }

        Timer {
            id: gaugeHide; interval: 1400; repeat: false
            onTriggered: gaugeWin.visible = false
        }

        Item {
            anchors.fill: parent
            rotation: -2.6

            Wid.ComicShape {
                anchors.fill: parent
                anchors.margins: 8
                points: [[0.03, 0.08], [0.99, 0.02], [0.96, 0.92], [0.00, 0.98]]
                fillColor: "#08080a"
                borderColor: "#fafafa"
                shadowColor: gaugeWin.kind === "volume" ? (gaugeWin.muted ? "#e6005c" : "#e60012") : "#f7c948"
                borderWidth: 2.8
                shadowDx: 6; shadowDy: 5
                halftone: true
            }

            Column {
                anchors.fill: parent
                anchors.leftMargin: 28; anchors.rightMargin: 26
                anchors.topMargin: 18; anchors.bottomMargin: 18
                spacing: 7

                Row {
                    width: parent.width
                    Text {
                        text: gaugeWin.kind === "volume"
                            ? (gaugeWin.muted ? "✕  AUDIO MUTED" : "♪  LEBLANC AUDIO")
                            : "☀  METAVERSE BRIGHTNESS"
                        color: gaugeWin.kind === "volume" ? "#e60012" : "#f7c948"
                        font.family: "Open Sans"; font.pixelSize: 12; font.weight: Font.Black; font.italic: true; font.letterSpacing: 1.8
                        width: parent.width - 60
                    }
                    Text {
                        text: gaugeWin.val + "%"
                        color: "#fafafa"
                        font.family: "MesloLGL Nerd Font Mono"; font.pixelSize: 15; font.weight: Font.Black
                        width: 60; horizontalAlignment: Text.AlignRight
                    }
                }

                Canvas {
                    id: gaugeBar
                    width: parent.width; height: 18
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        var sk = 10
                        ctx.beginPath(); ctx.moveTo(sk, 0); ctx.lineTo(width, 0); ctx.lineTo(width - sk, height); ctx.lineTo(0, height); ctx.closePath()
                        ctx.fillStyle = "#221b22"; ctx.fill()
                        ctx.strokeStyle = "#fafafa"; ctx.lineWidth = 1.6; ctx.stroke()

                        var frac = Math.max(0.0, Math.min(1.0, gaugeWin.animVal / 100.0))
                        var fw = (width - sk) * frac
                        if (fw > 2) {
                            ctx.beginPath(); ctx.moveTo(sk, 0); ctx.lineTo(sk + fw, 0); ctx.lineTo(fw, height); ctx.lineTo(0, height); ctx.closePath()
                            ctx.fillStyle = gaugeWin.muted ? "#695e66" : (gaugeWin.kind === "volume" ? "#e60012" : "#f7c948")
                            ctx.fill()
                        }
                    }
                }
            }
        }
    }

    // ═══════════════ P5R MANGA SPEECH-BUBBLE NOTIFICATIONS ═══════════════
    property LayerWindow toastWin: LayerWindow {
        layer: 3 // OVERLAY
        namespaceName: "p5r-phantom-toast"
        anchorTop: true
        anchorRight: true
        marginTop: P5R.barEdge === "top" ? 66 : 18
        marginRight: P5R.barEdge === "right" ? 80 : 18
        implicitWidth: 420
        implicitHeight: 132
        exclusiveZone: -1
        keyboardInteractivity: 0
        visible: false

        property string senderName: "PHANTOM"
        property string summary: ""
        property string body: ""
        property real slide: 0.0

        function push(snd, sum, bdy) {
            senderName = (snd && snd.length > 0) ? snd.toUpperCase() : "PHANTOM"
            summary = sum || ""
            body = bdy || ""
            visible = true
            slide = 0.0
            toastIn.restart()
            toastHide.restart()
        }

        NumberAnimation { id: toastIn; target: toastWin; property: "slide"; from: 0.0; to: 1.0; duration: 180; easing.type: Easing.OutBack }
        Timer { id: toastHide; interval: 4200; repeat: false; onTriggered: toastWin.visible = false }

        Item {
            anchors.fill: parent
            x: 420 * (1.0 - toastWin.slide)

            // Jagged Persona 5 Manga Speech Bubble with left-pointing comic tail
            Canvas {
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)

                    // Hard crimson offset shadow
                    ctx.beginPath()
                    ctx.moveTo(30, 24); ctx.lineTo(width - 8, 12); ctx.lineTo(width - 16, height - 12)
                    ctx.lineTo(42, height - 6); ctx.lineTo(28, height - 22); ctx.lineTo(6, height - 10); ctx.lineTo(22, height - 38)
                    ctx.closePath()
                    ctx.fillStyle = "#e60012"; ctx.fill()

                    // Crisp white cutout speech bubble border
                    ctx.beginPath()
                    ctx.moveTo(24, 18); ctx.lineTo(width - 14, 6); ctx.lineTo(width - 22, height - 18)
                    ctx.lineTo(36, height - 12); ctx.lineTo(22, height - 28); ctx.lineTo(0, height - 16); ctx.lineTo(16, height - 44)
                    ctx.closePath()
                    ctx.fillStyle = "#fafafa"; ctx.fill()

                    // Matte jet-black speech bubble interior
                    ctx.beginPath()
                    ctx.moveTo(29, 23); ctx.lineTo(width - 20, 12); ctx.lineTo(width - 27, height - 23)
                    ctx.lineTo(40, height - 17); ctx.lineTo(26, height - 32); ctx.lineTo(10, height - 23); ctx.lineTo(22, height - 45)
                    ctx.closePath()
                    ctx.fillStyle = "#08080a"; ctx.fill()
                }
            }

            // Overlapping tilted Sender Ribbon (like P5R dialogue character nameplate!)
            Rectangle {
                x: 34; y: 2
                width: Math.min(240, sndTxt.implicitWidth + 24)
                height: 24
                color: "#e60012"
                border.color: "#fafafa"; border.width: 2
                rotation: -3.2
                Text {
                    id: sndTxt
                    anchors.centerIn: parent
                    text: "★ " + toastWin.senderName
                    color: "#fafafa"
                    font.family: "Open Sans"; font.pixelSize: 10; font.weight: Font.Black; font.italic: true; font.letterSpacing: 1.6
                }
            }

            // Notification Summary + Body inside comic speech box
            Column {
                x: 40; y: 34; width: parent.width - 74
                spacing: 3
                Text {
                    width: parent.width
                    text: toastWin.summary
                    color: "#f7c948"
                    font.family: "Open Sans"; font.pixelSize: 14; font.weight: Font.Black; font.italic: true
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: toastWin.body
                    color: "#fafafa"
                    font.family: "Open Sans"; font.pixelSize: 12; font.weight: Font.DemiBold
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: toastWin.visible = false
            }
        }
    }

    property Connections osdConn: Connections {
        target: P5R
        function onOsdRequested(kind, val, muted) { gaugeWin.show(kind, val, muted) }
        function onToastRequested(snd, sum, bdy) { toastWin.push(snd, sum, bdy) }
    }
}
