import QtQuick
import P5R 1.0
import "../Widgets" as Wid

// Desktop Layer (layer 1 = BOTTOM) hosting:
// 1. Authentic Persona 5 Royal Skewed Calendar + Moon Phase + Mission Deadline Countdown HUD
// 2. Non-Box Kinetic Ransom-Note Time-of-Day + Radial Seconds Arc HUD
// Scene-aware smart placement: on Scene 0 (Pin 2 Ann PS4 Theme), slots cleanly into the open
// dark-magenta center-left panel (x: 275..645, y: 345..665) so ZERO character art, GET READY!! eyes,
// PS4 icons, Tarot card, or P5R logo are ever covered!
QtObject {
    id: hudRoot

    signal calendarClicked()
    signal powerClicked()

    property bool hudVisible: true
    property bool isPin2Scene: P5R.sceneIndex === 0

    property date now: new Date()
    property string hh: Qt.formatTime(now, "HH")
    property string mm: Qt.formatTime(now, "mm")
    property string ss: Qt.formatTime(now, "ss")
    property int secInt: now.getSeconds()
    property string monthNum: String(now.getMonth() + 1)
    property string dayNum: String(now.getDate())
    property string dayAbbr: Qt.formatDate(now, "ddd").toUpperCase()
    property string monthLong: Qt.formatDate(now, "MMMM yyyy").toUpperCase()

    property string todLabel: {
        var mins = now.getHours() * 60 + now.getMinutes()
        if (mins >= 300 && mins < 480) return "EARLY MORNING"
        if (mins >= 480 && mins < 720) return "MORNING"
        if (mins >= 720 && mins < 810) return "LUNCHTIME"
        if (mins >= 810 && mins < 930) return "AFTERNOON"
        if (mins >= 930 && mins < 1080) return "AFTER SCHOOL"
        if (mins >= 1080 && mins < 1320) return "EVENING"
        return "LATE NIGHT"
    }

    property string moonPhaseIcon: {
        var synodic = 29.53058867
        var known = new Date(2000, 0, 6, 18, 14, 0)
        var days = (now.getTime() - known.getTime()) / 86400000.0
        var phase = ((days % synodic) + synodic) % synodic
        var idx = Math.floor((phase / synodic) * 8) % 8
        var glyphs = ["🌑", "🌒", "🌓", "🌔", "🌕", "🌖", "🌗", "🌘"]
        return glyphs[idx]
    }

    function toggleHud() {
        hudVisible = !hudVisible
        P5R.playSfx(hudVisible ? "snap" : "close")
    }

    // 1 Hz timer — zero wasted frames when idle; auto-pauses when desktop is occluded
    property Timer clockTick: Timer {
        interval: 1000
        repeat: true
        running: P5R.desktopVisible && hudRoot.hudVisible
        onTriggered: {
            hudRoot.now = new Date()
            secArc.requestPaint()
        }
    }

    // ═══════════════ P5R IN-GAME CALENDAR + DEADLINE HUD ═══════════════
    property LayerWindow calHudWin: LayerWindow {
        layer: 1 // BOTTOM
        namespaceName: "p5r-phantom-cal-hud"
        anchorTop: true
        anchorLeft: true
        marginTop: hudRoot.isPin2Scene ? 344 : (P5R.barEdge === "top" ? 64 : 18)
        marginLeft: hudRoot.isPin2Scene ? (P5R.barEdge === "left" ? 286 : 272) : (P5R.barEdge === "left" ? 80 : 18)
        implicitWidth: 368
        implicitHeight: 162
        exclusiveZone: -1
        visible: hudRoot.hudVisible

        Item {
            anchors.fill: parent

            Canvas {
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)

                    // Outer crimson comic shadow
                    ctx.beginPath()
                    ctx.moveTo(18, 18); ctx.lineTo(260, 6); ctx.lineTo(286, 36)
                    ctx.lineTo(254, 108); ctx.lineTo(12, 122); ctx.lineTo(4, 52)
                    ctx.closePath()
                    ctx.fillStyle = "#e60012"; ctx.fill()

                    // Crisp stark white border
                    ctx.beginPath()
                    ctx.moveTo(12, 13); ctx.lineTo(252, 2); ctx.lineTo(276, 32)
                    ctx.lineTo(246, 101); ctx.lineTo(7, 114); ctx.lineTo(0, 47)
                    ctx.closePath()
                    ctx.fillStyle = "#fafafa"; ctx.fill()

                    // Matte jet-black core
                    ctx.beginPath()
                    ctx.moveTo(17, 18); ctx.lineTo(247, 8); ctx.lineTo(269, 34)
                    ctx.lineTo(240, 95); ctx.lineTo(13, 108); ctx.lineTo(6, 49)
                    ctx.closePath()
                    ctx.fillStyle = "#08080a"; ctx.fill()

                    // Halftone + crimson diagonal slash
                    ctx.save(); ctx.clip()
                    ctx.fillStyle = "rgba(250, 250, 250, 0.07)"
                    for (var y = 12; y < 108; y += 7) {
                        for (var x = 10; x < 268; x += 7) {
                            ctx.beginPath(); ctx.arc(x + ((y % 14) ? 3 : 0), y, 1.2, 0, Math.PI * 2); ctx.fill()
                        }
                    }
                    ctx.beginPath()
                    ctx.moveTo(116, 12); ctx.lineTo(126, 11); ctx.lineTo(100, 99); ctx.lineTo(90, 100)
                    ctx.closePath()
                    ctx.fillStyle = "#e60012"; ctx.fill()
                    ctx.restore()

                    // Overlapping Day-of-Week crimson badge
                    ctx.beginPath()
                    ctx.moveTo(234, 10); ctx.lineTo(348, 0); ctx.lineTo(336, 56); ctx.lineTo(226, 66)
                    ctx.closePath()
                    ctx.fillStyle = "#fafafa"; ctx.fill()
                    ctx.beginPath()
                    ctx.moveTo(239, 15); ctx.lineTo(342, 6); ctx.lineTo(331, 51); ctx.lineTo(231, 60)
                    ctx.closePath()
                    ctx.fillStyle = "#e60012"; ctx.fill()

                    // Moon phase diamond shard
                    ctx.beginPath()
                    ctx.moveTo(298, 62); ctx.lineTo(348, 75); ctx.lineTo(316, 112); ctx.lineTo(272, 98)
                    ctx.closePath()
                    ctx.fillStyle = "#fafafa"; ctx.fill()
                    ctx.beginPath()
                    ctx.moveTo(299, 66); ctx.lineTo(343, 78); ctx.lineTo(315, 107); ctx.lineTo(277, 95)
                    ctx.closePath()
                    ctx.fillStyle = "#161018"; ctx.fill()
                }
            }

            // Month Numeral
            Text {
                x: 20; y: 16; width: 82
                horizontalAlignment: Text.AlignHCenter
                text: hudRoot.monthNum
                color: "#fafafa"
                font.family: "Open Sans"; font.pixelSize: 50; font.weight: Font.Black; font.italic: true
                rotation: -7
            }

            // Day Numeral
            Text {
                x: 122; y: 12; width: 98
                horizontalAlignment: Text.AlignHCenter
                text: hudRoot.dayNum
                color: "#fafafa"
                font.family: "Open Sans"; font.pixelSize: 56; font.weight: Font.Black; font.italic: true
                rotation: -5
            }

            // Day of Week
            Text {
                x: 234; y: 14; width: 106
                horizontalAlignment: Text.AlignHCenter
                text: hudRoot.dayAbbr
                color: "#fafafa"
                font.family: "Open Sans"; font.pixelSize: 27; font.weight: Font.Black; font.italic: true
                rotation: -6.5
            }

            // Moon Phase
            Text {
                x: 288; y: 74; width: 42
                horizontalAlignment: Text.AlignHCenter
                text: hudRoot.moonPhaseIcon
                font.pixelSize: 18
            }

            // Month & Year sub-label
            Text {
                x: 22; y: 84
                text: hudRoot.monthLong
                color: "#f7c948"
                font.family: "Open Sans"; font.pixelSize: 10; font.weight: Font.Black; font.letterSpacing: 1.8
                rotation: -3.2
            }

            // Calling Card Mission Deadline Tape
            Item {
                x: 10; y: 114; width: 344; height: 42
                rotation: -2.2
                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.02, 0.14], [0.99, 0.02], [0.96, 0.88], [0.00, 0.98]]
                    fillColor: "#0a0a0c"
                    borderColor: "#fafafa"
                    shadowColor: "#e60012"
                    borderWidth: 1.8
                    shadowDx: 3.5; shadowDy: 3
                }
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left; anchors.leftMargin: 14
                    spacing: 9
                    Rectangle {
                        width: 40; height: 26; color: "#e60012"; rotation: -5
                        anchors.verticalCenter: parent.verticalCenter
                        Text {
                            anchors.centerIn: parent
                            text: String(P5R.daysUntilDeadline)
                            color: "#fafafa"
                            font.family: "Open Sans"; font.pixelSize: 18; font.weight: Font.Black; font.italic: true
                        }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 0
                        Text {
                            text: "DAYS UNTIL DEADLINE"
                            color: "#f7c948"
                            font.family: "Open Sans"; font.pixelSize: 8; font.weight: Font.Black; font.letterSpacing: 1.5
                        }
                        Text {
                            text: P5R.deadlineTitle
                            color: "#fafafa"
                            font.family: "Open Sans"; font.pixelSize: 11; font.weight: Font.Black; font.italic: true
                            elide: Text.ElideRight; width: 256
                        }
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: hudRoot.calendarClicked()
            }
        }
    }

    // ═══════════════ KINETIC NON-BOX RANSOM-NOTE TIME DISPLAY ═══════════════
    property LayerWindow timeHudWin: LayerWindow {
        layer: 1 // BOTTOM
        namespaceName: "p5r-phantom-time-hud"
        anchorTop: hudRoot.isPin2Scene
        anchorLeft: hudRoot.isPin2Scene
        anchorBottom: !hudRoot.isPin2Scene
        anchorRight: !hudRoot.isPin2Scene
        marginTop: hudRoot.isPin2Scene ? 514 : 0
        marginLeft: hudRoot.isPin2Scene ? (P5R.barEdge === "left" ? 286 : 272) : 0
        marginBottom: hudRoot.isPin2Scene ? 0 : 24
        marginRight: hudRoot.isPin2Scene ? 0 : (P5R.barEdge === "right" ? 84 : 24)
        implicitWidth: 360
        implicitHeight: 158
        exclusiveZone: -1
        visible: hudRoot.hudVisible

        function syncTimePos() {
            if (hudRoot.isPin2Scene) {
                var ml = P5R.barEdge === "left" ? 286 : 272
                applyEdgeLayout(true, false, true, false, 360, 158, -1, 514, 0, 0, ml)
            } else {
                var mr = P5R.barEdge === "right" ? 84 : 24
                applyEdgeLayout(false, true, false, true, 360, 158, -1, 0, mr, 24, 0)
            }
        }
        Connections {
            target: P5R
            function onSceneChanged() { timeHudWin.syncTimePos() }
            function onBarEdgeChanged() { timeHudWin.syncTimePos() }
        }

        Item {
            anchors.fill: parent

            // Sweeping Radial Crimson Seconds Arc + 16-point Starburst
            Canvas {
                id: secArc
                x: 248; y: 38; width: 102; height: 102
                onPaint: {
                    var ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    var cx = 51, cy = 51, r = 39

                    ctx.beginPath()
                    for (var i = 0; i < 16; i++) {
                        var ang = (i * Math.PI / 8) - Math.PI / 2
                        var rad = (i % 2 === 0) ? 46 : 35
                        var px = cx + Math.cos(ang) * rad
                        var py = cy + Math.sin(ang) * rad
                        if (i === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py)
                    }
                    ctx.closePath()
                    ctx.fillStyle = "#08080a"; ctx.fill()
                    ctx.strokeStyle = "#fafafa"; ctx.lineWidth = 2; ctx.stroke()

                    var frac = (hudRoot.secInt + 1) / 60.0
                    ctx.beginPath()
                    ctx.arc(cx, cy, r - 5, -Math.PI / 2, -Math.PI / 2 + frac * Math.PI * 2, false)
                    ctx.strokeStyle = "#e60012"
                    ctx.lineWidth = 5.5
                    ctx.stroke()

                    var tipAng = -Math.PI / 2 + frac * Math.PI * 2
                    ctx.beginPath()
                    ctx.arc(cx + Math.cos(tipAng) * (r - 5), cy + Math.sin(tipAng) * (r - 5), 4, 0, Math.PI * 2)
                    ctx.fillStyle = "#f7c948"; ctx.fill()
                }
            }

            Text {
                x: 248; y: 38; width: 102; height: 102
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                text: hudRoot.ss
                color: "#fafafa"
                font.family: "Open Sans"; font.pixelSize: 23; font.weight: Font.Black; font.italic: true
                rotation: -8
            }

            // Slanted Time-of-Day Ribbon
            Item {
                x: 10; y: 4; width: 242; height: 36
                rotation: -3.8
                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.03, 0.14], [0.99, 0.02], [0.95, 0.88], [0.00, 0.96]]
                    fillColor: "#e60012"
                    borderColor: "#fafafa"
                    shadowColor: "#08080a"
                    borderWidth: 2
                    shadowDx: 4; shadowDy: 3
                }
                Text {
                    anchors.centerIn: parent
                    text: hudRoot.todLabel
                    color: "#fafafa"
                    font.family: "Open Sans"; font.pixelSize: 16; font.weight: Font.Black; font.italic: true; font.letterSpacing: 2.0
                }
            }

            // Ransom-Note Staggered Calling-Card Digits
            Row {
                x: 6; y: 48
                spacing: 4

                Item {
                    width: 54; height: 74; rotation: -7; y: 2
                    Wid.ComicShape {
                        anchors.fill: parent
                        points: [[0.08, 0.02], [0.98, 0.08], [0.92, 0.98], [0.02, 0.92]]
                        fillColor: "#08080a"; borderColor: "#fafafa"; shadowColor: "#e60012"; borderWidth: 2.2
                    }
                    Text {
                        anchors.centerIn: parent; text: hudRoot.hh.charAt(0)
                        color: "#fafafa"; font.family: "Open Sans"; font.pixelSize: 46; font.weight: Font.Black; font.italic: true
                    }
                }
                Item {
                    width: 54; height: 74; rotation: 5; y: -5
                    Wid.ComicShape {
                        anchors.fill: parent
                        points: [[0.02, 0.08], [0.94, 0.02], [0.98, 0.92], [0.08, 0.98]]
                        fillColor: "#fafafa"; borderColor: "#08080a"; shadowColor: "#e60012"; borderWidth: 2.2
                    }
                    Text {
                        anchors.centerIn: parent; text: hudRoot.hh.charAt(1)
                        color: "#08080a"; font.family: "Open Sans"; font.pixelSize: 46; font.weight: Font.Black; font.italic: true
                    }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 11
                    Rectangle { width: 8; height: 8; color: "#e60012"; border.color: "#fafafa"; border.width: 1.4; rotation: 45 }
                    Rectangle { width: 8; height: 8; color: "#f7c948"; border.color: "#08080a"; border.width: 1.4; rotation: 45 }
                }
                Item {
                    width: 54; height: 74; rotation: -5; y: 3
                    Wid.ComicShape {
                        anchors.fill: parent
                        points: [[0.06, 0.04], [0.98, 0.02], [0.94, 0.96], [0.02, 0.94]]
                        fillColor: "#e60012"; borderColor: "#fafafa"; shadowColor: "#08080a"; borderWidth: 2.2
                    }
                    Text {
                        anchors.centerIn: parent; text: hudRoot.mm.charAt(0)
                        color: "#fafafa"; font.family: "Open Sans"; font.pixelSize: 46; font.weight: Font.Black; font.italic: true
                    }
                }
                Item {
                    width: 54; height: 74; rotation: 6; y: -3
                    Wid.ComicShape {
                        anchors.fill: parent
                        points: [[0.04, 0.06], [0.96, 0.04], [0.98, 0.96], [0.06, 0.92]]
                        fillColor: "#08080a"; borderColor: "#f7c948"; shadowColor: "#e6005c"; borderWidth: 2.2
                    }
                    Text {
                        anchors.centerIn: parent; text: hudRoot.mm.charAt(1)
                        color: "#f7c948"; font.family: "Open Sans"; font.pixelSize: 46; font.weight: Font.Black; font.italic: true
                    }
                }
            }

            // Bottom "TAKE YOUR TIME" signature strip (click -> Showtime Power!)
            Item {
                x: 24; y: 128; width: 204; height: 26; rotation: -2
                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.04, 0.06], [0.98, 0.02], [0.94, 0.94], [0.00, 0.98]]
                    fillColor: "#0a0a0c"; borderColor: "#e60012"; shadowColor: "#fafafa"; borderWidth: 1.5; shadowDx: 2; shadowDy: 2
                }
                Text {
                    anchors.centerIn: parent
                    text: "★ TAKE YOUR TIME ★"
                    color: "#fafafa"; font.family: "Open Sans"; font.pixelSize: 10; font.weight: Font.Black; font.letterSpacing: 1.8
                }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: hudRoot.powerClicked()
                }
            }
        }
    }
}
