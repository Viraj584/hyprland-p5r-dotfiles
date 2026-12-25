import QtQuick
import P5R 1.0
import "../Widgets" as Wid

// #3: Persona 5 Royal "LEBLANC / CONFIDANT" Quick Control Center Overlay (SUPER + X)
// Wi-Fi, Bluetooth, Brightness, Volume, Power Stance, and Hyprland Metaverse Third-Eye Shaders
LayerWindow {
    id: ctrlWin

    layer: 3 // OVERLAY
    namespaceName: "p5r-phantom-control"
    anchorTop: true; anchorBottom: true; anchorLeft: true; anchorRight: true
    exclusiveZone: -1
    keyboardInteractivity: visible ? 1 : 0
    visible: false

    property real reveal: 0.0

    function openOverlay() {
        P5R.refreshControlCenter()
        visible = true
        P5R.playSfx("slash")
        reveal = 0.0
        openAnim.restart()
        ctrlFocus.forceActiveFocus()
    }

    function closeOverlay() {
        if (!visible) return
        P5R.playSfx("close")
        visible = false
        reveal = 0.0
    }

    function toggleOverlay() {
        if (visible) closeOverlay()
        else openOverlay()
    }

    NumberAnimation { id: openAnim; target: ctrlWin; property: "reveal"; from: 0.0; to: 1.0; duration: 210; easing.type: Easing.OutExpo }

    Item {
        id: ctrlFocus
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ctrlWin.closeOverlay()

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.03, 0.02, 0.04, 0.62 * ctrlWin.reveal)
            MouseArea { anchors.fill: parent; onClicked: ctrlWin.closeOverlay() }
        }

        // Right-side Slanted Leblanc Confidant Command Drawer
        Item {
            width: 470
            height: Math.min(parent.height - 90, 790)
            anchors.right: parent.right
            anchors.rightMargin: 28 - 480 * (1.0 - ctrlWin.reveal)
            anchors.verticalCenter: parent.verticalCenter
            opacity: ctrlWin.reveal

            MouseArea { anchors.fill: parent }

            Wid.ComicShape {
                anchors.fill: parent
                points: [[0.03, 0.01], [0.99, 0.00], [0.97, 0.99], [0.00, 1.00]]
                fillColor: "#08080a"; borderColor: "#fafafa"; shadowColor: "#e60012"
                borderWidth: 3; shadowDx: 8; shadowDy: 8; halftone: true
            }

            Column {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 14

                // Header
                Row {
                    width: parent.width
                    spacing: 10
                    Item {
                        width: parent.width - 82; height: 44; rotation: -2.2
                        Wid.ComicShape {
                            anchors.fill: parent
                            points: [[0.03, 0.08], [0.98, 0.02], [0.95, 0.92], [0.00, 0.98]]
                            fillColor: "#e60012"; borderColor: "#fafafa"; shadowColor: "#f7c948"; borderWidth: 2
                        }
                        Text {
                            anchors.centerIn: parent; text: "★ LEBLANC CONFIDANT HUB"
                            color: "#fafafa"; font.family: "Open Sans"; font.pixelSize: 16; font.weight: Font.Black; font.italic: true; font.letterSpacing: 1.8
                        }
                    }
                    Item {
                        width: 70; height: 40; anchors.verticalCenter: parent.verticalCenter
                        Wid.ComicShape {
                            anchors.fill: parent
                            points: [[0.06, 0.06], [0.98, 0.02], [0.94, 0.94], [0.02, 0.98]]
                            fillColor: xM.containsMouse ? "#e60012" : "#161419"; borderColor: "#fafafa"; shadowColor: "#e60012"; borderWidth: 1.8
                        }
                        Text { anchors.centerIn: parent; text: "ESC"; color: "#fafafa"; font.family: "Open Sans"; font.pixelSize: 12; font.weight: Font.Black }
                        MouseArea { id: xM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ctrlWin.closeOverlay() }
                    }
                }

                // Slanted Interactive Volume & Brightness Gauges
                Column {
                    width: parent.width; spacing: 10

                    // Volume Bar
                    Item {
                        width: parent.width; height: 42
                        Wid.ComicShape {
                            anchors.fill: parent
                            points: [[0.02, 0.06], [0.99, 0.02], [0.98, 0.94], [0.00, 0.98]]
                            fillColor: "#131017"; borderColor: "#fafafa"; shadowColor: "#e60012"; borderWidth: 1.6
                        }
                        Row {
                            anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 14; spacing: 10
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: P5R.volumeMuted ? "✕ VOL" : "♪ VOL"
                                color: "#e60012"; font.family: "Open Sans"; font.pixelSize: 11; font.weight: Font.Black; font.italic: true; width: 46
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: P5R.volumeToggleMute() }
                            }
                            Item {
                                width: parent.width - 110; height: 16; anchors.verticalCenter: parent.verticalCenter
                                Rectangle { anchors.fill: parent; color: "#261f24" }
                                Rectangle { width: parent.width * Math.min(1.0, P5R.volumePercent / 100.0); height: parent.height; color: P5R.volumeMuted ? "#695e66" : "#e60012" }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: function(m) { P5R.setVolume(Math.round((m.x / width) * 100)) }
                                    onPositionChanged: function(m) { if (pressed) P5R.setVolume(Math.round(Math.max(0, Math.min(1, m.x / width)) * 100)) }
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter; width: 42; horizontalAlignment: Text.AlignRight
                                text: P5R.volumePercent + "%"; color: "#fafafa"; font.family: "MesloLGL Nerd Font Mono"; font.pixelSize: 11; font.weight: Font.Bold
                            }
                        }
                    }

                    // Brightness Bar
                    Item {
                        width: parent.width; height: 42
                        Wid.ComicShape {
                            anchors.fill: parent
                            points: [[0.02, 0.06], [0.99, 0.02], [0.98, 0.94], [0.00, 0.98]]
                            fillColor: "#131017"; borderColor: "#fafafa"; shadowColor: "#f7c948"; borderWidth: 1.6
                        }
                        Row {
                            anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 14; spacing: 10
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "☀ LUM"
                                color: "#f7c948"; font.family: "Open Sans"; font.pixelSize: 11; font.weight: Font.Black; font.italic: true; width: 46
                            }
                            Item {
                                width: parent.width - 110; height: 16; anchors.verticalCenter: parent.verticalCenter
                                Rectangle { anchors.fill: parent; color: "#26231a" }
                                Rectangle { width: parent.width * Math.min(1.0, P5R.brightnessPercent / 100.0); height: parent.height; color: "#f7c948" }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: function(m) { P5R.setBrightness(Math.round((m.x / width) * 100)) }
                                    onPositionChanged: function(m) { if (pressed) P5R.setBrightness(Math.round(Math.max(0.05, Math.min(1, m.x / width)) * 100)) }
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter; width: 42; horizontalAlignment: Text.AlignRight
                                text: P5R.brightnessPercent + "%"; color: "#f7c948"; font.family: "MesloLGL Nerd Font Mono"; font.pixelSize: 11; font.weight: Font.Bold
                            }
                        }
                    }
                }

                // Quick Toggle Row: Wi-Fi, Bluetooth, Stealth, SFX
                Row {
                    width: parent.width; spacing: 8
                    Repeater {
                        model: [
                            { id: "wifi", label: "WI-FI", on: P5R.wifiEnabled },
                            { id: "bt",   label: "BT",    on: P5R.btEnabled },
                            { id: "stl",  label: "STEALTH", on: P5R.stealthMode },
                            { id: "sfx",  label: "SFX",   on: P5R.sfxEnabled }
                        ]
                        delegate: Item {
                            width: (parent.width - 24) / 4; height: 42
                            Wid.ComicShape {
                                anchors.fill: parent
                                points: [[0.06, 0.06], [0.98, 0.02], [0.94, 0.94], [0.02, 0.98]]
                                fillColor: modelData.on ? "#e60012" : "#141117"
                                borderColor: modelData.on ? "#f7c948" : "#554a52"
                                shadowColor: modelData.on ? "#fafafa" : "transparent"
                                borderWidth: 2
                            }
                            Text {
                                anchors.centerIn: parent; text: modelData.label
                                color: "#fafafa"; font.family: "Open Sans"; font.pixelSize: 11; font.weight: Font.Black; font.italic: true
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.id === "wifi") P5R.toggleWifi()
                                    else if (modelData.id === "bt") P5R.toggleBluetooth()
                                    else if (modelData.id === "stl") P5R.toggleStealth()
                                    else P5R.toggleSfx()
                                }
                            }
                        }
                    }
                }

                // Power Stance Section
                Column {
                    width: parent.width; spacing: 6
                    Text { text: "POWER STANCE"; color: "#f7c948"; font.family: "Open Sans"; font.pixelSize: 11; font.weight: Font.Black; font.letterSpacing: 1.8 }
                    Row {
                        width: parent.width; spacing: 8
                        Repeater {
                            model: [
                                { id: "power-saver", label: "SNEAK" },
                                { id: "balanced",    label: "BALANCED" },
                                { id: "performance", label: "SHOWTIME" }
                            ]
                            delegate: Item {
                                property bool act: P5R.powerProfile === modelData.id
                                width: (parent.width - 16) / 3; height: 36
                                Wid.ComicShape {
                                    anchors.fill: parent
                                    points: [[0.06, 0.06], [0.98, 0.02], [0.94, 0.94], [0.02, 0.98]]
                                    fillColor: act ? "#f7c948" : "#141117"
                                    borderColor: act ? "#fafafa" : "#453b42"
                                    shadowColor: act ? "#e60012" : "transparent"; borderWidth: 1.8
                                }
                                Text {
                                    anchors.centerIn: parent; text: modelData.label
                                    color: act ? "#08080a" : "#fafafa"; font.family: "Open Sans"; font.pixelSize: 11; font.weight: Font.Black; font.italic: true
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: P5R.setPowerProfile(modelData.id) }
                            }
                        }
                    }
                }

                // Metaverse Third-Eye Screen Shaders
                Column {
                    width: parent.width; spacing: 6
                    Text { text: "THIRD EYE · SCREEN SHADERS"; color: "#e6005c"; font.family: "Open Sans"; font.pixelSize: 11; font.weight: Font.Black; font.letterSpacing: 1.8 }
                    Row {
                        width: parent.width; spacing: 8
                        Repeater {
                            model: [
                                { idx: 0, label: "WARMTH" },
                                { idx: 1, label: "CRIMSON" },
                                { idx: 2, label: "MANGA NOIR" }
                            ]
                            delegate: Item {
                                property bool act: P5R.activeShader === modelData.idx
                                width: (parent.width - 16) / 3; height: 38
                                Wid.ComicShape {
                                    anchors.fill: parent
                                    points: [[0.05, 0.06], [0.98, 0.02], [0.95, 0.94], [0.02, 0.98]]
                                    fillColor: act ? "#e6005c" : "#141117"
                                    borderColor: act ? "#f7c948" : "#453b42"
                                    shadowColor: act ? "#fafafa" : "transparent"; borderWidth: 1.8
                                }
                                Text {
                                    anchors.centerIn: parent; text: modelData.label
                                    color: "#fafafa"; font.family: "Open Sans"; font.pixelSize: 11; font.weight: Font.Black; font.italic: true
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: P5R.toggleShader(modelData.idx) }
                            }
                        }
                    }
                }

                // Wi-Fi Networks List
                Column {
                    width: parent.width; spacing: 5
                    Text { text: "WI-FI SIGNALS"; color: "#00d4ff"; font.family: "Open Sans"; font.pixelSize: 11; font.weight: Font.Black; font.letterSpacing: 1.8 }
                    Repeater {
                        model: P5R.wifiNetworks
                        delegate: Item {
                            width: parent.width; height: 34
                            Wid.ComicShape {
                                anchors.fill: parent
                                points: [[0.02, 0.06], [0.99, 0.02], [0.98, 0.94], [0.00, 0.98]]
                                fillColor: modelData.active ? "#241016" : (wfM.containsMouse ? "#1e1824" : "#121015")
                                borderColor: modelData.active ? "#e60012" : "#382f36"; shadowColor: "transparent"; borderWidth: 1.4
                            }
                            Row {
                                anchors.fill: parent; anchors.leftMargin: 14; anchors.rightMargin: 14
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: (modelData.active ? "★ " : "▸ ") + modelData.ssid
                                    color: modelData.active ? "#f7c948" : "#fafafa"
                                    font.family: "Open Sans"; font.pixelSize: 12; font.weight: modelData.active ? Font.Black : Font.DemiBold
                                    width: parent.width - 42; elide: Text.ElideRight
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter; width: 42; horizontalAlignment: Text.AlignRight
                                    text: modelData.signal + "%"; color: "#00d4ff"; font.family: "MesloLGL Nerd Font Mono"; font.pixelSize: 11
                                }
                            }
                            MouseArea { id: wfM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: P5R.connectWifi(modelData.ssid) }
                        }
                    }
                }

                // Paired Bluetooth Devices
                Column {
                    width: parent.width; spacing: 5
                    visible: P5R.btDevices.length > 0
                    Text { text: "BLUETOOTH CONFIDANTS"; color: "#f7c948"; font.family: "Open Sans"; font.pixelSize: 11; font.weight: Font.Black; font.letterSpacing: 1.8 }
                    Repeater {
                        model: P5R.btDevices
                        delegate: Item {
                            width: parent.width; height: 32
                            Wid.ComicShape {
                                anchors.fill: parent
                                points: [[0.02, 0.06], [0.99, 0.02], [0.98, 0.94], [0.00, 0.98]]
                                fillColor: btM.containsMouse ? "#241016" : "#121015"; borderColor: "#382f36"; shadowColor: "transparent"; borderWidth: 1.4
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.leftMargin: 14
                                text: "✦ " + modelData.name; color: "#fafafa"; font.family: "Open Sans"; font.pixelSize: 12; font.weight: Font.DemiBold
                                elide: Text.ElideRight; width: parent.width - 28
                            }
                            MouseArea { id: btM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: P5R.connectBluetooth(modelData.mac) }
                        }
                    }
                }
            }
        }
    }
}
