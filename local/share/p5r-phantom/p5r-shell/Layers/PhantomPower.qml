import QtQuick
import P5R 1.0
import "../Widgets" as Wid

// "SHOWTIME / TAKE YOUR HEART" Full-Screen Persona 5 Royal Battle-Wheel Power / Logout / Restart Overlay
LayerWindow {
    id: powerWin

    layer: 3 // OVERLAY
    namespaceName: "p5r-phantom-power"
    anchorTop: true; anchorBottom: true; anchorLeft: true; anchorRight: true
    exclusiveZone: -1
    keyboardInteractivity: visible ? 1 : 0
    visible: false

    property real reveal: 0.0
    property int selectedIdx: 0
    property bool confirmShutdown: false
    property int shutdownCountdown: 3

    property var actions: [
        { key: "L", title: "SAFE ROOM",         sub: "LOCK SESSION",   accent: "#00d4ff", angle: -10, xOff: -34, fn: "lock" },
        { key: "O", title: "RETURN TO LEBLANC", sub: "LOGOUT HYPRLAND", accent: "#f7c948", angle: -5,  xOff: -12, fn: "logout" },
        { key: "S", title: "TAKE YOUR TIME",    sub: "SUSPEND SYSTEM", accent: "#e6005c", angle: 0,   xOff: 6,   fn: "suspend" },
        { key: "R", title: "NEW GAME+",         sub: "REBOOT PC",      accent: "#fafafa", angle: 5,   xOff: -12, fn: "reboot" },
        { key: "X", title: "CHANGE OF HEART",   sub: "SHUTDOWN PC",    accent: "#e60012", angle: 10,  xOff: -34, fn: "shutdown" }
    ]

    function openOverlay() {
        confirmShutdown = false
        shutdownCountdown = 3
        shutdownTimer.stop()
        selectedIdx = 0
        visible = true
        P5R.playSfx("showtime")
        reveal = 0.0
        openAnim.restart()
        pwrFocus.forceActiveFocus()
    }

    function closeOverlay() {
        if (!visible) return
        shutdownTimer.stop()
        confirmShutdown = false
        P5R.playSfx("close")
        visible = false
        reveal = 0.0
    }

    function toggleOverlay() {
        if (visible) closeOverlay()
        else openOverlay()
    }

    function triggerAction(fn) {
        if (fn === "lock") { closeOverlay(); P5R.sessionLock() }
        else if (fn === "logout") { closeOverlay(); P5R.sessionLogout() }
        else if (fn === "suspend") { closeOverlay(); P5R.sessionSuspend() }
        else if (fn === "reboot") { closeOverlay(); P5R.sessionReboot() }
        else if (fn === "shutdown") {
            if (!confirmShutdown) {
                confirmShutdown = true
                shutdownCountdown = 3
                P5R.playSfx("slash")
                shutdownTimer.restart()
            } else {
                shutdownTimer.stop()
                closeOverlay()
                P5R.sessionShutdown()
            }
        }
    }

    Timer {
        id: shutdownTimer
        interval: 1000; repeat: true
        onTriggered: {
            powerWin.shutdownCountdown -= 1
            if (powerWin.shutdownCountdown <= 0) {
                shutdownTimer.stop()
                powerWin.closeOverlay()
                P5R.sessionShutdown()
            } else {
                P5R.playSfx("snap")
            }
        }
    }

    NumberAnimation {
        id: openAnim; target: powerWin; property: "reveal"
        from: 0.0; to: 1.0; duration: 240; easing.type: Easing.OutExpo
    }

    Item {
        id: pwrFocus
        anchors.fill: parent
        focus: true

        Keys.onPressed: function(ev) {
            if (ev.key === Qt.Key_Escape) {
                if (powerWin.confirmShutdown) {
                    shutdownTimer.stop()
                    powerWin.confirmShutdown = false
                    P5R.playSfx("close")
                } else {
                    powerWin.closeOverlay()
                }
            } else if (ev.key === Qt.Key_Up || ev.key === Qt.Key_K) {
                powerWin.selectedIdx = (powerWin.selectedIdx + 4) % 5
                P5R.playSfx("snap")
            } else if (ev.key === Qt.Key_Down || ev.key === Qt.Key_J) {
                powerWin.selectedIdx = (powerWin.selectedIdx + 1) % 5
                P5R.playSfx("snap")
            } else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) {
                powerWin.triggerAction(powerWin.actions[powerWin.selectedIdx].fn)
            } else if (ev.key === Qt.Key_L) { powerWin.triggerAction("lock") }
            else if (ev.key === Qt.Key_O) { powerWin.triggerAction("logout") }
            else if (ev.key === Qt.Key_S) { powerWin.triggerAction("suspend") }
            else if (ev.key === Qt.Key_R) { powerWin.triggerAction("reboot") }
            else if (ev.key === Qt.Key_X) { powerWin.triggerAction("shutdown") }
        }

        // Dramatic Persona 5 Royal Diagonal Crimson/Ink Split Backdrop
        Canvas {
            anchors.fill: parent
            opacity: powerWin.reveal
            onPaint: {
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)

                // Matte pitch black base
                ctx.fillStyle = "rgba(8, 8, 10, 0.90)"
                ctx.fillRect(0, 0, width, height)

                // Giant jagged crimson diagonal slash cutting left-to-center
                ctx.beginPath()
                ctx.moveTo(0, 0); ctx.lineTo(width * 0.54, 0)
                ctx.lineTo(width * 0.40, height); ctx.lineTo(0, height)
                ctx.closePath()
                ctx.fillStyle = "#e60012"; ctx.fill()

                // Stark white razor divider edge
                ctx.beginPath()
                ctx.moveTo(width * 0.54, 0); ctx.lineTo(width * 0.555, 0)
                ctx.lineTo(width * 0.415, height); ctx.lineTo(width * 0.40, height)
                ctx.closePath()
                ctx.fillStyle = "#fafafa"; ctx.fill()

                // Comic speed-lines radiating on the right
                ctx.strokeStyle = "rgba(250, 250, 250, 0.06)"
                ctx.lineWidth = 3
                for (var i = 0; i < 14; i++) {
                    var y0 = (i / 14.0) * height
                    ctx.beginPath()
                    ctx.moveTo(width * 0.42, height * 0.5)
                    ctx.lineTo(width, y0)
                    ctx.stroke()
                }
            }
            MouseArea { anchors.fill: parent; onClicked: powerWin.closeOverlay() }
        }

        // Left Stage: Dramatic Cut-In Portrait + "SHOWTIME" Calling Card Headline
        Item {
            width: parent.width * 0.44
            height: parent.height
            anchors.left: parent.left
            x: -140 * (1.0 - powerWin.reveal)
            opacity: powerWin.reveal

            // Slanted Comic Frame holding custom P5R Joker/Panther Cut-In Artwork
            Item {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left; anchors.leftMargin: 44
                width: Math.min(640, parent.width - 70)
                height: 360
                rotation: -4.5

                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.02, 0.06], [0.99, 0.00], [0.96, 0.94], [0.00, 1.00]]
                    fillColor: "#08080a"; borderColor: "#fafafa"; shadowColor: "#08080a"
                    borderWidth: 5; shadowDx: 14; shadowDy: 14
                }

                Image {
                    anchors.fill: parent
                    anchors.margins: 14
                    source: "file://" + P5R.themeDir + "/assets/joker-cutin.png"
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }

            // Giant Ransom-Note "SHOWTIME!!" Headline
            Item {
                anchors.top: parent.top; anchors.topMargin: 64
                anchors.left: parent.left; anchors.leftMargin: 48
                width: 460; height: 92; rotation: -6
                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.03, 0.12], [0.98, 0.02], [0.95, 0.90], [0.00, 0.98]]
                    fillColor: "#08080a"; borderColor: "#fafafa"; shadowColor: "#f7c948"; borderWidth: 3.5; shadowDx: 7; shadowDy: 6
                }
                Text {
                    anchors.centerIn: parent
                    text: powerWin.confirmShutdown ? ("SHUTDOWN IN " + powerWin.shutdownCountdown + "...") : "SHOWTIME!!"
                    color: powerWin.confirmShutdown ? "#f7c948" : "#fafafa"
                    font.family: "Open Sans"; font.pixelSize: 40; font.weight: Font.Black; font.italic: true; font.letterSpacing: 3
                }
            }

            // Bottom Hint Strip
            Item {
                anchors.bottom: parent.bottom; anchors.bottomMargin: 54
                anchors.left: parent.left; anchors.leftMargin: 52
                width: 440; height: 48; rotation: -2.5
                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.02, 0.08], [0.98, 0.02], [0.96, 0.92], [0.00, 0.98]]
                    fillColor: "#08080a"; borderColor: "#fafafa"; shadowColor: "transparent"; borderWidth: 2
                }
                Text {
                    anchors.centerIn: parent
                    text: powerWin.confirmShutdown
                        ? "PRESS [X] NOW TO CONFIRM · [ESC] TO ABORT"
                        : "KEYS: [L] [O] [S] [R] [X]  ·  [↑/↓] + [ENTER]  ·  [ESC] BACK"
                    color: "#f7c948"
                    font.family: "Open Sans"; font.pixelSize: 11; font.weight: Font.Black; font.letterSpacing: 1.2
                }
            }
        }

        // Right Stage: 5 Fan-Out Jagged Persona 5 Battle Command Blades (NOT a grid!)
        Column {
            anchors.right: parent.right; anchors.rightMargin: 96
            anchors.verticalCenter: parent.verticalCenter
            spacing: 22
            x: (parent.width - width - 96) + 160 * (1.0 - powerWin.reveal)
            opacity: powerWin.reveal

            Repeater {
                model: powerWin.actions
                delegate: Item {
                    property bool active: powerWin.selectedIdx === index || bladeM.containsMouse
                    width: active ? 500 : 450
                    height: 84
                    x: modelData.xOff + (active ? -24 : 0)
                    rotation: modelData.angle * 0.45
                    Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
                    Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

                    Wid.ComicShape {
                        anchors.fill: parent
                        points: [[0.06, 0.04], [0.99, 0.00], [0.94, 0.94], [0.00, 1.00]]
                        fillColor: active ? "#e60012" : "#0c0a0e"
                        borderColor: active ? "#f7c948" : "#fafafa"
                        shadowColor: active ? "#fafafa" : modelData.accent
                        borderWidth: active ? 3.5 : 2.2
                        shadowDx: active ? 8 : 5; shadowDy: active ? 7 : 5
                        halftone: true
                    }

                    // Keycap Diamond Badge on left of blade
                    Item {
                        width: 56; height: 56
                        anchors.left: parent.left; anchors.leftMargin: 22
                        anchors.verticalCenter: parent.verticalCenter
                        Wid.ComicShape {
                            anchors.fill: parent
                            points: [[0.50, 0.02], [0.98, 0.48], [0.50, 0.98], [0.02, 0.52]]
                            fillColor: active ? "#fafafa" : modelData.accent
                            borderColor: "#08080a"; shadowColor: "transparent"; borderWidth: 2
                        }
                        Text {
                            anchors.centerIn: parent
                            text: modelData.key
                            color: "#08080a"
                            font.family: "Open Sans"; font.pixelSize: 22; font.weight: Font.Black; font.italic: true
                        }
                    }

                    // Blade Title + Subtext
                    Column {
                        anchors.left: parent.left; anchors.leftMargin: 94
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Text {
                            text: modelData.title
                            color: "#fafafa"
                            font.family: "Open Sans"; font.pixelSize: 24; font.weight: Font.Black; font.italic: true; font.letterSpacing: 1.5
                        }
                        Text {
                            text: modelData.sub
                            color: active ? "#f7c948" : "#b8aeb5"
                            font.family: "Open Sans"; font.pixelSize: 11; font.weight: Font.Bold; font.letterSpacing: 2.0
                        }
                    }

                    MouseArea {
                        id: bladeM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: {
                            if (powerWin.selectedIdx !== index) {
                                powerWin.selectedIdx = index
                                P5R.playSfx("snap")
                            }
                        }
                        onClicked: powerWin.triggerAction(modelData.fn)
                    }
                }
            }
        }
    }
}
