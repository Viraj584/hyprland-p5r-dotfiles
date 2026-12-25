import QtQuick
import P5R 1.0
import "../Widgets" as Wid

LayerWindow {
    id: barWin

    signal openCalendar()
    signal openPower()
    signal openLauncher()
    signal openSwitcher()
    signal openControl()
    signal openKeybinds()

    property string edge: P5R.barEdge
    property bool vertical: edge === "left" || edge === "right"

    layer: 2 // TOP
    namespaceName: "p5r-phantom-bar"
    visible: true
    keyboardInteractivity: 0

    // Initial layout synced immediately on load & on every edge flip
    function syncEdge() {
        if (P5R.barEdge === "left") {
            applyEdgeLayout(true, true, true, false, 68, 0, 62, 0, 0, 0, 0)
        } else if (P5R.barEdge === "right") {
            applyEdgeLayout(true, true, false, true, 68, 0, 62, 0, 0, 0, 0)
        } else {
            applyEdgeLayout(true, false, true, true, 0, 56, 50, 0, 0, 0, 0)
        }
    }

    Component.onCompleted: syncEdge()
    Connections {
        target: P5R
        function onBarEdgeChanged() { barWin.syncEdge() }
    }

    // ═══════════════ TOP HORIZONTAL PERSONA 5 ROYAL BAR ═══════════════
    Item {
        id: horizBar
        anchors.fill: parent
        visible: !barWin.vertical

        // Left: Phantom Crest Launcher + Active Window Manga Ribbon
        Row {
            id: leftCluster
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            // Tilted Diamond Phantom Launcher Emblem
            Item {
                width: 46; height: 46
                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.50, 0.04], [0.96, 0.44], [0.54, 0.96], [0.04, 0.56]]
                    fillColor: launchMouse.containsMouse ? "#e60012" : "#0a0a0c"
                    borderColor: "#fafafa"
                    shadowColor: launchMouse.containsMouse ? "#f7c948" : "#e60012"
                    borderWidth: 2.2
                    shadowDx: 3; shadowDy: 3
                }
                Text {
                    anchors.centerIn: parent
                    text: "★"
                    font.pixelSize: 20
                    font.weight: Font.Black
                    color: launchMouse.containsMouse ? "#f7c948" : "#e60012"
                    rotation: launchMouse.containsMouse ? 18 : -10
                    Behavior on rotation { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                }
                MouseArea {
                    id: launchMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function(m) {
                        if (m.button === Qt.RightButton) {
                            P5R.playSfx("slash")
                            P5R.runDetached("python3", [P5R.themeDir + "/menu.py"])
                        } else {
                            barWin.openLauncher()
                        }
                    }
                }
            }

            // Active Window Skewed Manga Ribbon
            Item {
                width: Math.min(280, Math.max(130, winLabel.implicitWidth + 36))
                height: 38
                anchors.verticalCenter: parent.verticalCenter
                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.04, 0.08], [0.99, 0.02], [0.95, 0.92], [0.00, 0.98]]
                    fillColor: "#0a0a0c"
                    borderColor: "#fafafa"
                    shadowColor: "#e60012"
                    accentStripe: "#e60012"
                    halftone: true
                    borderWidth: 2
                    shadowDx: 3; shadowDy: 3
                }
                Text {
                    id: winLabel
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left; anchors.leftMargin: 16
                    anchors.right: parent.right; anchors.rightMargin: 12
                    text: P5R.activeWindowTitle.length > 0 ? P5R.activeWindowTitle.toUpperCase() : "PHANTOM HIDEOUT"
                    color: "#fafafa"
                    font.family: "Open Sans"
                    font.pixelSize: 11
                    font.weight: Font.Black
                    font.italic: true
                    elide: Text.ElideRight
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: barWin.openSwitcher()
                }
            }

            // Leblanc Spinning Vinyl Media Disc (only visible when player active)
            Item {
                visible: P5R.hasPlayer
                width: visible ? Math.min(210, mediaTxt.implicitWidth + 56) : 0
                height: 38
                anchors.verticalCenter: parent.verticalCenter
                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.03, 0.14], [0.97, 0.04], [0.99, 0.88], [0.06, 0.96]]
                    fillColor: "#140910"
                    borderColor: "#e6005c"
                    shadowColor: "#fafafa"
                    borderWidth: 1.8
                    shadowDx: 2.5; shadowDy: 2.5
                }
                // Spinning vinyl disc
                Canvas {
                    id: vinylH
                    width: 26; height: 26
                    anchors.left: parent.left; anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    rotation: 0
                    RotationAnimator on rotation {
                        from: 0; to: 360; duration: 4800
                        loops: Animation.Infinite
                        running: P5R.isPlaying && P5R.hasPlayer && !P5R.stealthMode
                    }
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        ctx.beginPath(); ctx.arc(13, 13, 12, 0, Math.PI * 2); ctx.fillStyle = "#08080a"; ctx.fill()
                        ctx.strokeStyle = "#fafafa"; ctx.lineWidth = 1.5; ctx.stroke()
                        ctx.beginPath(); ctx.arc(13, 13, 8, 0.2, 2.2); ctx.strokeStyle = "#e6005c"; ctx.lineWidth = 1.2; ctx.stroke()
                        ctx.beginPath(); ctx.arc(13, 13, 4.5, 0, Math.PI * 2); ctx.fillStyle = "#e60012"; ctx.fill()
                        ctx.beginPath(); ctx.arc(13, 13, 1.5, 0, Math.PI * 2); ctx.fillStyle = "#f7c948"; ctx.fill()
                    }
                }
                Text {
                    id: mediaTxt
                    anchors.left: vinylH.right; anchors.leftMargin: 8
                    anchors.right: parent.right; anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: P5R.trackTitle
                    color: "#fafafa"
                    font.family: "Open Sans"
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function(m) {
                        if (m.button === Qt.RightButton) P5R.mediaNext()
                        else if (m.button === Qt.MiddleButton) P5R.mediaPrevious()
                        else P5R.mediaToggle()
                    }
                }
            }
        }

        // Center: Jagged Starburst Palaces (Workspaces 1..8 + active)
        Row {
            id: wsClusterH
            anchors.centerIn: parent
            spacing: 4

            Repeater {
                model: 8
                delegate: Item {
                    property int wsId: index + 1
                    property bool isActive: P5R.activeWorkspace === wsId
                    property bool isOcc: P5R.occupiedWorkspaces.indexOf(wsId) !== -1
                    width: isActive ? Math.max(98, wsTxt.implicitWidth + 24) : 30
                    height: isActive ? 42 : 34
                    anchors.verticalCenter: parent.verticalCenter
                    Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }

                    Wid.ComicShape {
                        anchors.fill: parent
                        points: isActive
                            ? [[0.06, 0.04], [0.99, 0.10], [0.94, 0.96], [0.01, 0.88]]
                            : (index % 2 === 0
                                ? [[0.10, 0.12], [0.96, 0.04], [0.90, 0.88], [0.04, 0.96]]
                                : [[0.04, 0.06], [0.90, 0.14], [0.96, 0.94], [0.10, 0.86]])
                        fillColor: isActive ? P5R.activePalaceAccent : (isOcc ? "#161419" : "#0a0a0c")
                        borderColor: isActive ? "#fafafa" : (isOcc ? "#fafafa" : "#4b4148")
                        shadowColor: isActive ? "#f7c948" : (isOcc ? "#e60012" : "transparent")
                        borderWidth: isActive ? 2.4 : 1.5
                        shadowDx: isActive ? 3.5 : 2
                        shadowDy: isActive ? 3.5 : 2
                    }
                    Text {
                        id: wsTxt
                        anchors.centerIn: parent
                        text: isActive ? ("★" + wsId + " " + P5R.palaceNameFor(wsId)) : String(wsId)
                        color: isActive ? "#fafafa" : (isOcc ? "#f7c948" : "#80757d")
                        font.family: "Open Sans"
                        font.pixelSize: isActive ? 11 : 11
                        font.weight: Font.Black
                        font.italic: true
                        rotation: isActive ? -3 : (index % 2 === 0 ? -4 : 4)
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: P5R.switchWorkspace(wsId)
                    }
                }
            }
        }

        // Right: Battle HP/SP Bars + Pin 2 Jagged Comic Action Icons + Showtime Power Crest
        Row {
            id: rightCluster
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 7

            // P5R Battle HP (Battery) & SP (Dynamic CPU / RAM / Temp — click to cycle mode)
            Item {
                id: vitalsBox
                property int spMode: 0 // 0 = CPU %, 1 = RAM %, 2 = TEMP
                property real targetSp: spMode === 0 ? P5R.cpuPercent : (spMode === 1 ? P5R.ramPercent : Math.max(0, Math.min(100, (P5R.cpuTemp - 28) * 1.5)))
                property real animSp: targetSp
                property real animHp: P5R.batteryPercent
                Behavior on animSp { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
                Behavior on animHp { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
                onAnimSpChanged: spCanvas.requestPaint()
                onAnimHpChanged: hpCanvas.requestPaint()

                width: 204; height: 48
                anchors.verticalCenter: parent.verticalCenter

                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.03, 0.04], [0.99, 0.04], [0.97, 0.96], [0.01, 0.96]]
                    fillColor: "#08080a"
                    borderColor: "#fafafa"
                    shadowColor: "#e60012"
                    borderWidth: 2
                    shadowDx: 3; shadowDy: 3
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left; anchors.leftMargin: 15
                    anchors.right: parent.right; anchors.rightMargin: 14
                    spacing: 4

                    // HP = Battery %
                    Row {
                        width: parent.width
                        spacing: 6
                        Text {
                            text: P5R.batteryCharging ? "HP+" : "HP"
                            color: P5R.batteryCharging ? "#f7c948" : "#e60012"
                            font.family: "Open Sans"; font.pixelSize: 10; font.weight: Font.Black; font.italic: true
                            width: 24
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Canvas {
                            id: hpCanvas
                            width: 104; height: 9
                            anchors.verticalCenter: parent.verticalCenter
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.clearRect(0, 0, width, height)
                                var skew = 5
                                // Trough
                                ctx.beginPath(); ctx.moveTo(skew, 0); ctx.lineTo(width, 0); ctx.lineTo(width - skew, height); ctx.lineTo(0, height); ctx.closePath()
                                ctx.fillStyle = "#261f24"; ctx.fill()
                                // Animated fill
                                var frac = Math.max(0.0, Math.min(1.0, vitalsBox.animHp / 100.0))
                                var fw = (width - skew) * frac
                                if (fw > 1) {
                                    ctx.beginPath(); ctx.moveTo(skew, 0); ctx.lineTo(skew + fw, 0); ctx.lineTo(fw, height); ctx.lineTo(0, height); ctx.closePath()
                                    ctx.fillStyle = P5R.batteryCharging ? "#f7c948" : (P5R.batteryPercent < 20 ? "#ff2e4c" : "#e60012"); ctx.fill()
                                }
                            }
                        }
                        Text {
                            text: P5R.batteryPercent + "%"
                            color: "#fafafa"; font.family: "MesloLGL Nerd Font Mono"; font.pixelSize: 10; font.weight: Font.Bold
                            width: 34; horizontalAlignment: Text.AlignRight
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    // SP = Dynamic CPU % (default) / RAM % / TEMP (click to switch)
                    Row {
                        width: parent.width
                        spacing: 6
                        Text {
                            text: vitalsBox.spMode === 0 ? "SP" : (vitalsBox.spMode === 1 ? "MP" : "TP")
                            color: vitalsBox.spMode === 2 ? "#f7c948" : "#00d4ff"
                            font.family: "Open Sans"; font.pixelSize: 10; font.weight: Font.Black; font.italic: true
                            width: 24
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Canvas {
                            id: spCanvas
                            width: 104; height: 9
                            anchors.verticalCenter: parent.verticalCenter
                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.clearRect(0, 0, width, height)
                                var skew = 5
                                // Trough
                                ctx.beginPath(); ctx.moveTo(skew, 0); ctx.lineTo(width, 0); ctx.lineTo(width - skew, height); ctx.lineTo(0, height); ctx.closePath()
                                ctx.fillStyle = "#1b242c"; ctx.fill()
                                // Dynamic smoothly animated fill
                                var frac = Math.max(0.04, Math.min(1.0, vitalsBox.animSp / 100.0))
                                var fw = (width - skew) * frac
                                ctx.beginPath(); ctx.moveTo(skew, 0); ctx.lineTo(skew + fw, 0); ctx.lineTo(fw, height); ctx.lineTo(0, height); ctx.closePath()
                                ctx.fillStyle = vitalsBox.animSp > 80 ? "#e6005c" : (vitalsBox.spMode === 2 ? "#f7c948" : "#00d4ff"); ctx.fill()
                            }
                        }
                        Text {
                            text: vitalsBox.spMode === 0 ? (P5R.cpuPercent + "%") : (vitalsBox.spMode === 1 ? (P5R.ramPercent + "%") : (P5R.cpuTemp + "°"))
                            color: vitalsBox.spMode === 2 ? "#f7c948" : "#00d4ff"
                            font.family: "MesloLGL Nerd Font Mono"; font.pixelSize: 10; font.weight: Font.Bold
                            width: 34; horizontalAlignment: Text.AlignRight
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        vitalsBox.spMode = (vitalsBox.spMode + 1) % 3
                        P5R.playSfx("snap")
                    }
                }
            }

            // Volume Comic Badge (scroll to change, click to mute)
            Item {
                width: 64; height: 36
                anchors.verticalCenter: parent.verticalCenter
                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.08, 0.06], [0.96, 0.12], [0.92, 0.94], [0.02, 0.88]]
                    fillColor: P5R.volumeMuted ? "#331218" : "#0a0a0c"
                    borderColor: P5R.volumeMuted ? "#e60012" : "#fafafa"
                    shadowColor: "#e6005c"
                    borderWidth: 1.8
                    shadowDx: 2.5; shadowDy: 2.5
                }
                Text {
                    anchors.centerIn: parent
                    text: (P5R.volumeMuted ? "✕ " : "♪ ") + P5R.volumePercent + "%"
                    color: P5R.volumeMuted ? "#ff5c70" : "#fafafa"
                    font.family: "MesloLGL Nerd Font Mono"; font.pixelSize: 10; font.weight: Font.Bold
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: P5R.volumeToggleMute()
                    onWheel: function(w) { if (w.angleDelta.y > 0) P5R.volumeUp(); else P5R.volumeDown() }
                }
            }

            // Pin 2-Style Jagged Comic Action Badges (Keybinds, Calendar, Control Hub, Flip, Scene, Stealth, SFX)
            Repeater {
                model: [
                    { id: "keys",    glyph: "⌨",  tip: "KEYS",  col: "#f7c948", accent: "#e60012" },
                    { id: "cal",     glyph: "📅", tip: "CAL",   col: "#fafafa", accent: "#e60012" },
                    { id: "ctrl",    glyph: "⚙",  tip: "HUB",   col: "#00d4ff", accent: "#e6005c" },
                    { id: "flip",    glyph: "⇄",  tip: "SIDE",  col: "#f7c948", accent: "#e6005c" },
                    { id: "scene",   glyph: "✦",  tip: "BG",    col: "#fafafa", accent: "#e6005c" },
                    { id: "stealth", glyph: "⚡", tip: "PERF",  col: P5R.stealthMode ? "#f7c948" : "#fafafa", accent: P5R.stealthMode ? "#f7c948" : "#00d4ff" },
                    { id: "sfx",     glyph: P5R.sfxEnabled ? "🔊" : "🔇", tip: "SFX", col: P5R.sfxEnabled ? "#fafafa" : "#776c74", accent: "#e60012" }
                ]
                delegate: Item {
                    width: modelData.id === "keys" ? 54 : 34
                    height: 36
                    anchors.verticalCenter: parent.verticalCenter
                    Wid.ComicShape {
                        anchors.fill: parent
                        points: index % 2 === 0
                            ? [[0.10, 0.04], [0.96, 0.14], [0.88, 0.96], [0.04, 0.86]]
                            : [[0.06, 0.14], [0.92, 0.04], [0.96, 0.88], [0.10, 0.96]]
                        fillColor: actMouse.containsMouse ? modelData.accent : "#0a0a0c"
                        borderColor: "#fafafa"
                        shadowColor: modelData.accent
                        borderWidth: 1.8
                        shadowDx: 2.5; shadowDy: 2.5
                    }
                    Text {
                        anchors.centerIn: parent
                        text: modelData.id === "keys" ? "KEYS" : modelData.glyph
                        color: actMouse.containsMouse ? "#08080a" : modelData.col
                        font.family: modelData.id === "keys" ? "Open Sans" : ""
                        font.pixelSize: modelData.id === "keys" ? 10 : 13
                        font.weight: Font.Black
                        font.italic: modelData.id === "keys"
                    }
                    MouseArea {
                        id: actMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.id === "keys") barWin.openKeybinds()
                            else if (modelData.id === "cal") barWin.openCalendar()
                            else if (modelData.id === "ctrl") barWin.openControl()
                            else if (modelData.id === "flip") P5R.cycleBarEdge()
                            else if (modelData.id === "scene") P5R.cycleScene()
                            else if (modelData.id === "stealth") P5R.toggleStealth()
                            else if (modelData.id === "sfx") P5R.toggleSfx()
                        }
                    }
                }
            }

            // Showtime Power Crest (Jagged Crimson Star Diamond)
            Item {
                width: 44; height: 42
                anchors.verticalCenter: parent.verticalCenter
                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.50, 0.02], [0.98, 0.38], [0.76, 0.98], [0.22, 0.96], [0.02, 0.36]]
                    fillColor: pwrMouse.containsMouse ? "#fafafa" : "#e60012"
                    borderColor: "#fafafa"
                    shadowColor: "#08080a"
                    borderWidth: 2.2
                    shadowDx: 3; shadowDy: 3
                }
                Text {
                    anchors.centerIn: parent
                    text: "⏻"
                    color: pwrMouse.containsMouse ? "#e60012" : "#fafafa"
                    font.pixelSize: 17
                    font.weight: Font.Black
                }
                MouseArea {
                    id: pwrMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: barWin.openPower()
                }
            }
        }
    }

    // ═══════════════ LEFT / RIGHT VERTICAL PERSONA 5 ROYAL SIDEBAR ═══════════════
    Item {
        id: vertBar
        anchors.fill: parent
        visible: barWin.vertical

        // Top of vertical bar: Phantom Crest + Flip Back + Mini Clock
        Column {
            anchors.top: parent.top; anchors.topMargin: 10
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            Item {
                width: 48; height: 48
                anchors.horizontalCenter: parent.horizontalCenter
                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.50, 0.04], [0.96, 0.44], [0.54, 0.96], [0.04, 0.56]]
                    fillColor: vLaunch.containsMouse ? "#e60012" : "#0a0a0c"
                    borderColor: "#fafafa"; shadowColor: "#e60012"; borderWidth: 2.2
                }
                Text {
                    anchors.centerIn: parent; text: "★"
                    font.pixelSize: 21; font.weight: Font.Black
                    color: vLaunch.containsMouse ? "#f7c948" : "#e60012"
                }
                MouseArea {
                    id: vLaunch; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: barWin.openLauncher()
                }
            }

            // Flip Bar Edge Button (Left -> Right -> Top)
            Item {
                width: 48; height: 34
                anchors.horizontalCenter: parent.horizontalCenter
                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.06, 0.08], [0.96, 0.02], [0.92, 0.92], [0.04, 0.98]]
                    fillColor: vFlip.containsMouse ? "#f7c948" : "#0a0a0c"
                    borderColor: "#fafafa"; shadowColor: "#e6005c"; borderWidth: 1.8
                }
                Text {
                    anchors.centerIn: parent
                    text: barWin.edge === "left" ? "⇥" : "⇧"
                    color: vFlip.containsMouse ? "#08080a" : "#f7c948"
                    font.pixelSize: 16; font.weight: Font.Black
                }
                MouseArea {
                    id: vFlip; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: P5R.cycleBarEdge()
                }
            }

            // Spinning Vinyl Disc (vertical mode)
            Item {
                visible: P5R.hasPlayer
                width: 44; height: 44
                anchors.horizontalCenter: parent.horizontalCenter
                Canvas {
                    anchors.fill: parent
                    RotationAnimator on rotation {
                        from: 0; to: 360; duration: 4800
                        loops: Animation.Infinite
                        running: P5R.isPlaying && P5R.hasPlayer && !P5R.stealthMode
                    }
                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        ctx.beginPath(); ctx.arc(22, 22, 18, 0, Math.PI * 2); ctx.fillStyle = "#08080a"; ctx.fill()
                        ctx.strokeStyle = "#fafafa"; ctx.lineWidth = 2; ctx.stroke()
                        ctx.beginPath(); ctx.arc(22, 22, 11, 0.3, 2.4); ctx.strokeStyle = "#e6005c"; ctx.lineWidth = 1.6; ctx.stroke()
                        ctx.beginPath(); ctx.arc(22, 22, 6, 0, Math.PI * 2); ctx.fillStyle = "#e60012"; ctx.fill()
                        ctx.beginPath(); ctx.arc(22, 22, 2, 0, Math.PI * 2); ctx.fillStyle = "#f7c948"; ctx.fill()
                    }
                }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: function(m) { if (m.button === Qt.RightButton) P5R.mediaNext(); else P5R.mediaToggle() }
                }
            }
        }

        // Center of vertical bar: Stacked Jagged Starburst Workspaces 1..8
        Column {
            anchors.centerIn: parent
            spacing: 6
            Repeater {
                model: 8
                delegate: Item {
                    property int wsId: index + 1
                    property bool isActive: P5R.activeWorkspace === wsId
                    property bool isOcc: P5R.occupiedWorkspaces.indexOf(wsId) !== -1
                    width: isActive ? 48 : 36
                    height: isActive ? 42 : 32
                    anchors.horizontalCenter: parent.horizontalCenter
                    Wid.ComicShape {
                        anchors.fill: parent
                        points: isActive
                            ? [[0.10, 0.04], [0.98, 0.16], [0.88, 0.96], [0.02, 0.84]]
                            : [[0.08, 0.12], [0.94, 0.04], [0.90, 0.88], [0.04, 0.96]]
                        fillColor: isActive ? "#e60012" : (isOcc ? "#161419" : "#0a0a0c")
                        borderColor: isActive ? "#fafafa" : (isOcc ? "#fafafa" : "#4b4148")
                        shadowColor: isActive ? "#f7c948" : (isOcc ? "#e60012" : "transparent")
                        borderWidth: isActive ? 2.4 : 1.5
                    }
                    Text {
                        anchors.centerIn: parent
                        text: isActive ? ("★" + wsId) : String(wsId)
                        color: isActive ? "#fafafa" : (isOcc ? "#f7c948" : "#80757d")
                        font.family: "Open Sans"; font.pixelSize: isActive ? 13 : 11; font.weight: Font.Black; font.italic: true
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: P5R.switchWorkspace(wsId)
                    }
                }
            }
        }

        // Bottom of vertical bar: Compact Vertical HP/SP Vitals + Quick Actions + Showtime Power
        Column {
            anchors.bottom: parent.bottom; anchors.bottomMargin: 10
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 7

            // Vertical HP / SP Plaque
            Item {
                width: 56; height: 68
                anchors.horizontalCenter: parent.horizontalCenter
                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.05, 0.04], [0.96, 0.06], [0.94, 0.96], [0.04, 0.93]]
                    fillColor: "#0a0a0c"; borderColor: "#fafafa"; shadowColor: "#e60012"; borderWidth: 1.8
                }
                Column {
                    anchors.centerIn: parent; spacing: 4
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "HP " + P5R.batteryPercent
                        color: P5R.batteryCharging ? "#f7c948" : "#e60012"
                        font.family: "MesloLGL Nerd Font Mono"; font.pixelSize: 9; font.weight: Font.Black
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "SP " + P5R.cpuPercent
                        color: "#00d4ff"
                        font.family: "MesloLGL Nerd Font Mono"; font.pixelSize: 9; font.weight: Font.Black
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: (P5R.volumeMuted ? "✕" : "♪") + P5R.volumePercent
                        color: "#fafafa"
                        font.family: "MesloLGL Nerd Font Mono"; font.pixelSize: 9; font.weight: Font.Bold
                    }
                }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: P5R.volumeToggleMute()
                    onWheel: function(w) { if (w.angleDelta.y > 0) P5R.volumeUp(); else P5R.volumeDown() }
                }
            }

            // Quick Action Mini-Shards
            Repeater {
                model: [
                    { id: "keys",    glyph: "⌨",  accent: "#f7c948" },
                    { id: "cal",     glyph: "📅", accent: "#e60012" },
                    { id: "scene",   glyph: "✦",  accent: "#e6005c" },
                    { id: "stealth", glyph: "⚡", accent: P5R.stealthMode ? "#f7c948" : "#00d4ff" },
                    { id: "sfx",     glyph: P5R.sfxEnabled ? "🔊" : "🔇", accent: "#e60012" }
                ]
                delegate: Item {
                    width: 42; height: 34
                    anchors.horizontalCenter: parent.horizontalCenter
                    Wid.ComicShape {
                        anchors.fill: parent
                        points: [[0.08, 0.06], [0.96, 0.14], [0.90, 0.94], [0.04, 0.86]]
                        fillColor: vAct.containsMouse ? modelData.accent : "#0a0a0c"
                        borderColor: "#fafafa"; shadowColor: modelData.accent; borderWidth: 1.8
                    }
                    Text {
                        anchors.centerIn: parent; text: modelData.glyph
                        color: vAct.containsMouse ? "#08080a" : "#fafafa"; font.pixelSize: 13
                    }
                    MouseArea {
                        id: vAct; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.id === "keys") barWin.openKeybinds()
                            else if (modelData.id === "cal") barWin.openCalendar()
                            else if (modelData.id === "scene") P5R.cycleScene()
                            else if (modelData.id === "stealth") P5R.toggleStealth()
                            else if (modelData.id === "sfx") P5R.toggleSfx()
                        }
                    }
                }
            }

            // Power Star Crest
            Item {
                width: 48; height: 46
                anchors.horizontalCenter: parent.horizontalCenter
                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.50, 0.02], [0.98, 0.38], [0.76, 0.98], [0.22, 0.96], [0.02, 0.36]]
                    fillColor: vPwr.containsMouse ? "#fafafa" : "#e60012"
                    borderColor: "#fafafa"; shadowColor: "#08080a"; borderWidth: 2.2
                }
                Text {
                    anchors.centerIn: parent; text: "⏻"
                    color: vPwr.containsMouse ? "#e60012" : "#fafafa"; font.pixelSize: 18; font.weight: Font.Black
                }
                MouseArea {
                    id: vPwr; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: barWin.openPower()
                }
            }
        }
    }
}
