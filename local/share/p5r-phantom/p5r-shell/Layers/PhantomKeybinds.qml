import QtQuick
import P5R 1.0
import "../Widgets" as Wid

// Native Persona 5 Royal Controls / Keybinds Reference Overlay (Top Bar + SUPER+F1)
LayerWindow {
    id: kbWin

    layer: 3 // OVERLAY
    namespaceName: "p5r-phantom-keybinds"
    anchorTop: true; anchorBottom: true; anchorLeft: true; anchorRight: true
    exclusiveZone: -1
    keyboardInteractivity: visible ? 1 : 0
    visible: false

    property real reveal: 0.0
    property string query: ""
    property string activeGroup: "ALL"
    property var filtered: []

    readonly property var allBinds: [
        // PHANTOM SHELL
        { group: "PHANTOM", keys: "SUPER + SPACE",        desc: "Meta-Nav App Launcher (Scrollable · Includes Flatpaks & Sober)" },
        { group: "PHANTOM", keys: "SUPER + TAB",          desc: "Palace Window Switcher (All Open Windows)" },
        { group: "PHANTOM", keys: "SUPER + F1",           desc: "Open / Close Controls & Keybinds Sheet (Also Top Bar KEYS)" },
        { group: "PHANTOM", keys: "SUPER + K",            desc: "Persona 5 Royal Interactive Calendar & Deadlines" },
        { group: "PHANTOM", keys: "SUPER + X",            desc: "Leblanc Control Center (Wi-Fi, Bluetooth, Power, Shaders)" },
        { group: "PHANTOM", keys: "SUPER + B",            desc: "Flip Top Bar Orientation (Top ↔ Left ↔ Right)" },
        { group: "PHANTOM", keys: "SUPER + M",            desc: "Cycle Live Wallpapers (Lovers HD / Panther / Metaverse Moon)" },
        { group: "PHANTOM", keys: "SUPER + SHIFT + P",    desc: "Stealth / Max Performance Mode (Pauses Live Wallpaper)" },
        { group: "PHANTOM", keys: "SUPER + SHIFT + M",    desc: "Toggle Persona 5 Royal UI Sound Effects" },
        { group: "PHANTOM", keys: "SUPER + SHIFT + H",    desc: "Show / Hide Desktop Clock & Calendar HUD" },
        { group: "PHANTOM", keys: "SUPER + H",            desc: "Open Hideout Quick Deck (Pinned Apps + Telemetry)" },
        { group: "PHANTOM", keys: "SUPER + ALT + C",      desc: "Showtime Power Wheel (Shutdown, Restart, Logout, Lock)" },

        // APPS & TOOLS
        { group: "APPS",    keys: "SUPER + I",            desc: "Launch Phantom Forge Custom IDE" },
        { group: "APPS",    keys: "SUPER + ENTER",        desc: "Open Kitty Terminal" },
        { group: "APPS",    keys: "SUPER + W",            desc: "Open Zen Browser (P5R Hideout New Tab)" },
        { group: "APPS",    keys: "SUPER + E",            desc: "Open Dolphin File Manager" },
        { group: "APPS",    keys: "SUPER + T",            desc: "Open Text Editor" },
        { group: "APPS",    keys: "SUPER + C",            desc: "Open Calculator" },
        { group: "APPS",    keys: "SUPER + V",            desc: "Open Clipboard History" },
        { group: "APPS",    keys: "SUPER + P",            desc: "Color Picker (Hyprpicker)" },
        { group: "APPS",    keys: "PRINT / SUPER+PRINT",  desc: "Screenshot Region / Full Screen" },
        { group: "APPS",    keys: "CTRL + SHIFT + ESC",   desc: "System Monitor (btop)" },

        // WINDOWS & TABS
        { group: "WINDOWS", keys: "SUPER + Q",            desc: "Close Active Window" },
        { group: "WINDOWS", keys: "SUPER + F / D",        desc: "True Fullscreen / Maximize Window" },
        { group: "WINDOWS", keys: "SUPER + ALT + SPACE",  desc: "Toggle Floating Window" },
        { group: "WINDOWS", keys: "SUPER + J",            desc: "Toggle Split Direction" },
        { group: "WINDOWS", keys: "SUPER + G",            desc: "Toggle P5R Tabbed Window Group" },
        { group: "WINDOWS", keys: "SUPER + ALT + ← / →",  desc: "Slide Between Tabs in Window Group" },
        { group: "WINDOWS", keys: "SUPER + SHIFT + G",    desc: "Lock / Unlock Active Tab Group" },
        { group: "WINDOWS", keys: "SUPER+CTRL+ALT+ARROWS",desc: "Merge / Pull Window Into or Out of Tab Group" },
        { group: "WINDOWS", keys: "SUPER + ARROWS",       desc: "Move Focus Left / Right / Up / Down" },
        { group: "WINDOWS", keys: "SUPER + SHIFT + ARROWS", desc: "Swap / Move Window Position" },
        { group: "WINDOWS", keys: "SUPER + LMB / RMB",    desc: "Drag Move / Drag Resize Window" },

        // PALACES (WORKSPACES)
        { group: "PALACES", keys: "SUPER + 1..9 / 0",     desc: "Jump to Palace Workspace 1–10" },
        { group: "PALACES", keys: "SUPER + SHIFT + 1..0", desc: "Move Active Window to Palace 1–10" },
        { group: "PALACES", keys: "SUPER + S / SHIFT+S",  desc: "Toggle Scratchpad / Send Window to Scratchpad" },
        { group: "PALACES", keys: "SUPER + SCROLL",       desc: "Cycle Next / Previous Workspace" },
        { group: "PALACES", keys: "SUPER + CTRL + ← / →", desc: "Jump Adjacent Workspace on Monitor" },

        // HARDWARE & MEDIA
        { group: "MEDIA",   keys: "VOL + / - / MUTE",     desc: "P5R Slanted Battle-Gauge Volume OSD" },
        { group: "MEDIA",   keys: "BRIGHT + / -",         desc: "P5R Slanted Battle-Gauge Brightness OSD" },
        { group: "MEDIA",   keys: "PLAY / NEXT / PREV",   desc: "Control Leblanc Stereo Media Player" },
        { group: "MEDIA",   keys: "SUPER+BKSP+↑/↓/←",     desc: "Manual Fan Speed Up / Down / Auto" },
        { group: "MEDIA",   keys: "SUPER + L",            desc: "Lock Screen (Hyprlock)" },
        { group: "MEDIA",   keys: "SUPER + + / -",        desc: "Desktop Magnifier Zoom In / Out" },

        // PHANTOM FORGE IDE
        { group: "IDE",     keys: "CTRL + ENTER",         desc: "Run / Compile Active Code (with Strict Coach)" },
        { group: "IDE",     keys: "CTRL + K",             desc: "Command Palette (Jump to Any of 100 Chapters)" },
        { group: "IDE",     keys: "ALT + S",              desc: "Syntax Cheat-Sheet & 4-Language Rosetta Bridge" },
        { group: "IDE",     keys: "ALT + B",              desc: "Search & Read All 13 Uploaded Books (8,179 Pages)" },
        { group: "IDE",     keys: "ALT + R",              desc: "FSRS Daily Recall Katas, Port-This, Book Rules & Telemetry" }
    ]

    function rebuild() {
        var q = query.trim().toLowerCase()
        var out = []
        for (var i = 0; i < allBinds.length; i++) {
            var it = allBinds[i]
            if (activeGroup !== "ALL" && it.group !== activeGroup) continue
            if (q === "" || it.keys.toLowerCase().indexOf(q) !== -1 || it.desc.toLowerCase().indexOf(q) !== -1 || it.group.toLowerCase().indexOf(q) !== -1) {
                out.push(it)
            }
        }
        filtered = out
    }

    function openOverlay() {
        query = ""
        kbSearch.text = ""
        activeGroup = "ALL"
        rebuild()
        kbList.contentY = 0
        visible = true
        P5R.playSfx("slash")
        reveal = 0.0
        kbAnim.restart()
        kbSearch.forceActiveFocus()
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

    NumberAnimation {
        id: kbAnim; target: kbWin; property: "reveal"
        from: 0.0; to: 1.0; duration: 190; easing.type: Easing.OutExpo
    }

    Item {
        anchors.fill: parent

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.03, 0.02, 0.04, 0.80 * kbWin.reveal)
            MouseArea { anchors.fill: parent; onClicked: kbWin.closeOverlay() }
        }

        Item {
            width: Math.min(parent.width - 70, 920)
            height: Math.min(parent.height - 80, 680)
            anchors.centerIn: parent
            scale: 0.90 + 0.10 * kbWin.reveal
            opacity: kbWin.reveal

            MouseArea { anchors.fill: parent }

            Wid.ComicShape {
                anchors.fill: parent
                points: [[0.015, 0.02], [0.99, 0.00], [0.985, 0.98], [0.00, 1.00]]
                fillColor: "#0a0a0c"; borderColor: "#fafafa"; shadowColor: "#e60012"
                borderWidth: 3.5; shadowDx: 10; shadowDy: 10; halftone: true
            }

            // Header Banner + Close Button
            Row {
                anchors.top: parent.top; anchors.topMargin: 20
                anchors.left: parent.left; anchors.leftMargin: 28
                spacing: 12

                Item {
                    width: 246; height: 42; rotation: -2.5
                    Wid.ComicShape {
                        anchors.fill: parent
                        points: [[0.03, 0.08], [0.98, 0.02], [0.95, 0.92], [0.00, 0.98]]
                        fillColor: "#e60012"; borderColor: "#fafafa"; shadowColor: "#f7c948"; borderWidth: 2
                    }
                    Text {
                        anchors.centerIn: parent; text: "★ CONTROLS // KEYS"
                        color: "#fafafa"; font.family: "Open Sans"; font.pixelSize: 16; font.weight: Font.Black; font.italic: true; font.letterSpacing: 1.5
                    }
                }

                // Category filter chips
                Repeater {
                    model: ["ALL", "PHANTOM", "APPS", "WINDOWS", "PALACES", "MEDIA", "IDE"]
                    delegate: Item {
                        property bool act: kbWin.activeGroup === modelData
                        width: modelData.length * 8 + 22
                        height: 32
                        anchors.verticalCenter: parent.verticalCenter
                        Wid.ComicShape {
                            anchors.fill: parent
                            points: [[0.06, 0.06], [0.97, 0.02], [0.93, 0.94], [0.02, 0.98]]
                            fillColor: act ? "#f7c948" : "#161419"
                            borderColor: "#fafafa"; shadowColor: act ? "#e60012" : "transparent"; borderWidth: 1.6
                        }
                        Text {
                            anchors.centerIn: parent; text: modelData
                            color: act ? "#08080a" : "#fafafa"
                            font.family: "Open Sans"; font.pixelSize: 10; font.weight: Font.Black; font.italic: true
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                kbWin.activeGroup = modelData
                                kbWin.rebuild()
                                kbList.contentY = 0
                                P5R.playSfx("snap")
                            }
                        }
                    }
                }
            }

            // Close Button
            Item {
                anchors.top: parent.top; anchors.topMargin: 22
                anchors.right: parent.right; anchors.rightMargin: 26
                width: 36; height: 36
                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.08, 0.06], [0.96, 0.10], [0.90, 0.94], [0.04, 0.90]]
                    fillColor: clsMouse.containsMouse ? "#e60012" : "#161419"
                    borderColor: "#fafafa"; borderWidth: 1.8
                }
                Text { anchors.centerIn: parent; text: "✕"; color: "#fafafa"; font.pixelSize: 14; font.weight: Font.Black }
                MouseArea {
                    id: clsMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: kbWin.closeOverlay()
                }
            }

            // Search Input
            Item {
                anchors.top: parent.top; anchors.topMargin: 76
                anchors.left: parent.left; anchors.leftMargin: 28
                anchors.right: parent.right; anchors.rightMargin: 28
                height: 46

                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.01, 0.08], [0.99, 0.02], [0.98, 0.94], [0.00, 0.98]]
                    fillColor: "#141218"; borderColor: "#fafafa"; shadowColor: "#e60012"; borderWidth: 2
                    accentStripe: "#f7c948"
                }

                TextInput {
                    id: kbSearch
                    anchors.fill: parent; anchors.leftMargin: 22; anchors.rightMargin: 20
                    color: "#fafafa"; selectionColor: "#e60012"
                    font.family: "Open Sans"; font.pixelSize: 15; font.weight: Font.Bold
                    verticalAlignment: TextInput.AlignVCenter
                    onTextChanged: { kbWin.query = text; kbWin.rebuild(); kbList.contentY = 0 }
                    Keys.onEscapePressed: kbWin.closeOverlay()
                    Keys.onDownPressed: {
                        var maxY = Math.max(0, kbList.contentHeight - kbList.height)
                        kbList.contentY = Math.min(maxY, kbList.contentY + 64)
                    }
                    Keys.onUpPressed: {
                        kbList.contentY = Math.max(0, kbList.contentY - 64)
                    }
                }

                Text {
                    visible: kbSearch.text.length === 0
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left; anchors.leftMargin: 22
                    text: "FILTER KEYBINDS (E.G. SOBER, LAUNCHER, TAB, BAR, IDE, SCREENSHOT)..."
                    color: "#7c727a"; font.family: "Open Sans"; font.pixelSize: 13; font.italic: true
                }
            }

            // Scrollable Keybinds List
            Item {
                anchors.top: parent.top; anchors.topMargin: 136
                anchors.bottom: parent.bottom; anchors.bottomMargin: 48
                anchors.left: parent.left; anchors.leftMargin: 28
                anchors.right: parent.right; anchors.rightMargin: 28

                ListView {
                    id: kbList
                    anchors.fill: parent
                    anchors.rightMargin: 12
                    clip: true
                    spacing: 5
                    boundsBehavior: Flickable.StopAtBounds
                    model: kbWin.filtered

                    WheelHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onWheel: function(ev) {
                            var step = (ev.angleDelta.y > 0) ? -90 : 90
                            var maxY = Math.max(0, kbList.contentHeight - kbList.height)
                            kbList.contentY = Math.max(0, Math.min(maxY, kbList.contentY + step))
                        }
                    }

                    delegate: Item {
                        width: kbList.width
                        height: 38

                        Rectangle {
                            anchors.fill: parent
                            color: index % 2 === 0 ? "#131117" : "#0e0d12"
                            border.color: "#2b2329"
                            border.width: 1
                        }

                        Row {
                            anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                            spacing: 12

                            // Group tag
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 68
                                text: modelData.group
                                color: modelData.group === "PHANTOM" ? "#e60012" : (modelData.group === "IDE" ? "#00d4ff" : "#f7c948")
                                font.family: "MesloLGL Nerd Font Mono"; font.pixelSize: 10; font.weight: Font.Black
                            }

                            // Slanted Keycap Badge
                            Item {
                                width: 204; height: 26
                                anchors.verticalCenter: parent.verticalCenter
                                Wid.ComicShape {
                                    anchors.fill: parent
                                    points: [[0.03, 0.06], [0.99, 0.00], [0.97, 0.94], [0.00, 1.00]]
                                    fillColor: "#1d1820"; borderColor: "#fafafa"; shadowColor: "#e60012"; borderWidth: 1.4; shadowDx: 2; shadowDy: 2
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.keys
                                    color: "#f7c948"
                                    font.family: "MesloLGL Nerd Font Mono"; font.pixelSize: 11; font.weight: Font.Bold
                                }
                            }

                            // Description
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 296
                                text: modelData.desc
                                color: "#fafafa"
                                font.family: "Open Sans"; font.pixelSize: 12; font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            onWheel: function(w) {
                                var step = (w.angleDelta.y > 0) ? -90 : 90
                                var maxY = Math.max(0, kbList.contentHeight - kbList.height)
                                kbList.contentY = Math.max(0, Math.min(maxY, kbList.contentY + step))
                            }
                        }
                    }
                }

                // P5R Crimson Scrollbar
                Rectangle {
                    visible: kbList.contentHeight > kbList.height
                    anchors.right: parent.right; anchors.top: parent.top; anchors.bottom: parent.bottom
                    width: 6; color: "#1b161d"
                    Rectangle {
                        width: parent.width
                        height: Math.max(28, parent.height * (kbList.height / Math.max(1, kbList.contentHeight)))
                        y: (parent.height - height) * (kbList.contentY / Math.max(1, kbList.contentHeight - kbList.height))
                        color: "#e60012"; border.color: "#f7c948"; border.width: 1
                    }
                }
            }

            Text {
                anchors.bottom: parent.bottom; anchors.bottomMargin: 22
                anchors.left: parent.left; anchors.leftMargin: 30
                text: kbWin.filtered.length + " SHORTCUTS  ·  TYPE TO FILTER  ·  SCROLL / ↑↓  ·  ESC TO CLOSE"
                color: "#8f838b"
                font.family: "MesloLGL Nerd Font Mono"; font.pixelSize: 10; font.weight: Font.Bold
            }
        }
    }
}
