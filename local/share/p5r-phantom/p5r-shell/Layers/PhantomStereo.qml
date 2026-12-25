import QtQuick
import P5R 1.0
import "../Widgets" as Wid

// #5: Compact Tilted "LEBLANC STEREO" Desktop Media & Equalizer Widget
// Appears cleanly ONLY when media is active and auto-pauses equalizer animation when occluded or paused!
LayerWindow {
    id: stereoWin

    layer: 1 // BOTTOM
    namespaceName: "p5r-phantom-stereo"
    anchorTop: true
    anchorLeft: true
    marginTop: P5R.barEdge === "top" ? 66 : 18
    marginLeft: P5R.sceneIndex === 0 ? 506 : (P5R.barEdge === "left" ? 464 : 408)
    implicitWidth: 324
    implicitHeight: 96
    exclusiveZone: -1
    keyboardInteractivity: 0
    visible: P5R.hasPlayer

    property int eqTick: 0
    Timer {
        interval: 150
        repeat: true
        running: P5R.hasPlayer && P5R.isPlaying && P5R.animationsActive
        onTriggered: {
            stereoWin.eqTick = (stereoWin.eqTick + 1) % 64
            eqCanvas.requestPaint()
        }
    }

    Item {
        anchors.fill: parent
        rotation: -2.2

        Wid.ComicShape {
            anchors.fill: parent
            anchors.margins: 6
            points: [[0.03, 0.08], [0.99, 0.02], [0.96, 0.92], [0.00, 0.98]]
            fillColor: "#08080a"
            borderColor: "#fafafa"
            shadowColor: "#e6005c"
            borderWidth: 2.2
            shadowDx: 4.5; shadowDy: 4
            halftone: true
        }

        // Spinning Leblanc Vinyl / Album Art Disc
        Item {
            width: 58; height: 58
            anchors.left: parent.left; anchors.leftMargin: 18
            anchors.verticalCenter: parent.verticalCenter

            Canvas {
                anchors.fill: parent
                RotationAnimator on rotation {
                    from: 0; to: 360; duration: 4200
                    loops: Animation.Infinite
                    running: P5R.hasPlayer && P5R.isPlaying && P5R.animationsActive
                }
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.beginPath(); ctx.arc(29, 29, 26, 0, Math.PI * 2); ctx.fillStyle = "#100e14"; ctx.fill()
                    ctx.strokeStyle = "#fafafa"; ctx.lineWidth = 2; ctx.stroke()
                    ctx.beginPath(); ctx.arc(29, 29, 19, 0.3, 2.3); ctx.strokeStyle = "#e6005c"; ctx.lineWidth = 1.6; ctx.stroke()
                    ctx.beginPath(); ctx.arc(29, 29, 13, 3.3, 5.4); ctx.strokeStyle = "#f7c948"; ctx.lineWidth = 1.4; ctx.stroke()
                    ctx.beginPath(); ctx.arc(29, 29, 9, 0, Math.PI * 2); ctx.fillStyle = "#e60012"; ctx.fill()
                    ctx.beginPath(); ctx.arc(29, 29, 3, 0, Math.PI * 2); ctx.fillStyle = "#fafafa"; ctx.fill()
                }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: P5R.mediaToggle() }
        }

        // Track Title + Animated 10-bar P5R Comic Equalizer + Controls
        Column {
            anchors.left: parent.left; anchors.leftMargin: 86
            anchors.right: parent.right; anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Text {
                width: parent.width
                text: P5R.trackTitle.toUpperCase()
                color: "#fafafa"
                font.family: "Open Sans"; font.pixelSize: 11; font.weight: Font.Black; font.italic: true
                elide: Text.ElideRight
            }

            Row {
                width: parent.width
                spacing: 8

                // Animated 10-bar P5R Crimson/Gold Equalizer
                Canvas {
                    id: eqCanvas
                    width: 110; height: 22
                    anchors.verticalCenter: parent.verticalCenter
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        var bars = 10
                        var bw = 8
                        for (var i = 0; i < bars; i++) {
                            var h = P5R.isPlaying
                                ? 5 + Math.abs(Math.sin(stereoWin.eqTick * 0.45 + i * 0.95) * Math.cos(stereoWin.eqTick * 0.22 + i * 0.4)) * 16
                                : 4
                            ctx.fillStyle = (i % 3 === 0) ? "#e60012" : ((i % 3 === 1) ? "#e6005c" : "#f7c948")
                            ctx.fillRect(i * (bw + 3), height - h, bw, h)
                        }
                    }
                }

                // Prev / Play-Pause / Next jagged micro-buttons
                Row {
                    spacing: 4
                    anchors.verticalCenter: parent.verticalCenter
                    Repeater {
                        model: [
                            { g: "⏮", act: "prev" },
                            { g: P5R.isPlaying ? "⏸" : "▶", act: "toggle" },
                            { g: "⏭", act: "next" }
                        ]
                        delegate: Rectangle {
                            width: 24; height: 22
                            color: mBtn.containsMouse ? "#e60012" : "#18141d"
                            border.color: "#fafafa"; border.width: 1.2
                            Text { anchors.centerIn: parent; text: modelData.g; color: "#fafafa"; font.pixelSize: 10 }
                            MouseArea {
                                id: mBtn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.act === "prev") P5R.mediaPrevious()
                                    else if (modelData.act === "next") P5R.mediaNext()
                                    else P5R.mediaToggle()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
