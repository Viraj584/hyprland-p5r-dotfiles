import QtQuick
import P5R 1.0
import "../Widgets" as Wid

// Persona 5 Royal Meta-Nav Quick Launcher & Palace Window Switcher (Scrollable + Flatpak-aware)
LayerWindow {
    id: navWin

    layer: 3 // OVERLAY
    namespaceName: "p5r-phantom-launcher"
    anchorTop: true; anchorBottom: true; anchorLeft: true; anchorRight: true
    exclusiveZone: -1
    keyboardInteractivity: visible ? 1 : 0
    visible: false

    property string mode: "apps" // "apps" | "windows"
    property string query: ""
    property int currentIdx: 0
    property real reveal: 0.0
    property var filtered: []

    function rebuildList() {
        var q = query.trim().toLowerCase()
        var src = (mode === "windows") ? P5R.openWindows : P5R.apps
        var prefixMatches = []
        var nameMatches = []
        var otherMatches = []
        for (var i = 0; i < src.length; i++) {
            var it = src[i]
            if (mode === "windows") {
                var title = (it.title || "").toLowerCase()
                var cls = (it.cls || "").toLowerCase()
                if (q === "") {
                    prefixMatches.push(it)
                } else if (title.indexOf(q) === 0 || cls.indexOf(q) === 0) {
                    prefixMatches.push(it)
                } else if (title.indexOf(q) !== -1 || cls.indexOf(q) !== -1) {
                    nameMatches.push(it)
                }
            } else {
                var nm = (it.name || "").toLowerCase()
                var extra = ((it.genericName || "") + " " + (it.keywords || "") + " " + (it.comment || "") + " " + (it.category || "")).toLowerCase()
                if (q === "") {
                    prefixMatches.push(it)
                } else if (nm.indexOf(q) === 0) {
                    prefixMatches.push(it)
                } else if (nm.indexOf(q) !== -1) {
                    nameMatches.push(it)
                } else if (extra.indexOf(q) !== -1) {
                    otherMatches.push(it)
                }
            }
        }
        filtered = prefixMatches.concat(nameMatches).concat(otherMatches)
        if (currentIdx >= filtered.length) currentIdx = 0
        if (appList.count > 0) appList.positionViewAtIndex(currentIdx, ListView.Contain)
    }

    function moveSelection(delta) {
        if (filtered.length === 0) return
        currentIdx = (currentIdx + delta + filtered.length) % filtered.length
        appList.positionViewAtIndex(currentIdx, ListView.Contain)
        P5R.playSfx("snap")
    }

    function openOverlay(targetMode) {
        mode = targetMode || "apps"
        query = ""
        searchBox.text = ""
        currentIdx = 0
        if (mode === "windows") P5R.refreshWindows()
        else P5R.refreshApps()
        rebuildList()
        appList.contentY = 0
        visible = true
        P5R.playSfx("slash")
        reveal = 0.0
        openAnim.restart()
        searchBox.forceActiveFocus()
    }

    function closeOverlay() {
        if (!visible) return
        P5R.playSfx("close")
        visible = false
        reveal = 0.0
    }

    function toggleOverlay(targetMode) {
        if (visible && mode === targetMode) closeOverlay()
        else openOverlay(targetMode)
    }

    function activateCurrent() {
        if (filtered.length === 0) return
        var it = filtered[currentIdx]
        closeOverlay()
        if (mode === "windows") P5R.focusWindow(it.address)
        else P5R.launchApp(it.exec)
    }

    Connections {
        target: P5R
        function onAppsChanged() { if (navWin.visible && navWin.mode === "apps") navWin.rebuildList() }
        function onWindowsChanged() { if (navWin.visible && navWin.mode === "windows") navWin.rebuildList() }
    }

    NumberAnimation {
        id: openAnim; target: navWin; property: "reveal"
        from: 0.0; to: 1.0; duration: 190; easing.type: Easing.OutExpo
    }

    Item {
        anchors.fill: parent

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.03, 0.02, 0.04, 0.78 * navWin.reveal)
            MouseArea { anchors.fill: parent; onClicked: navWin.closeOverlay() }
        }

        // Slanted Persona 5 Meta-Nav Container
        Item {
            width: Math.min(parent.width - 80, 780)
            height: Math.min(parent.height - 90, 640)
            anchors.centerIn: parent
            scale: 0.90 + 0.10 * navWin.reveal
            opacity: navWin.reveal

            MouseArea { anchors.fill: parent }

            Wid.ComicShape {
                anchors.fill: parent
                points: [[0.02, 0.02], [0.99, 0.00], [0.98, 0.98], [0.00, 1.00]]
                fillColor: "#0a0a0c"; borderColor: "#fafafa"; shadowColor: "#e60012"
                borderWidth: 3.5; shadowDx: 10; shadowDy: 10; halftone: true
            }

            // Top Meta-Nav Banner + Mode Tabs
            Row {
                anchors.top: parent.top; anchors.topMargin: 22
                anchors.left: parent.left; anchors.leftMargin: 28
                spacing: 12

                Item {
                    width: 210; height: 42; rotation: -3
                    Wid.ComicShape {
                        anchors.fill: parent
                        points: [[0.04, 0.08], [0.98, 0.02], [0.94, 0.92], [0.00, 0.98]]
                        fillColor: "#e60012"; borderColor: "#fafafa"; shadowColor: "#f7c948"; borderWidth: 2
                    }
                    Text {
                        anchors.centerIn: parent; text: "★ META-NAV"
                        color: "#fafafa"; font.family: "Open Sans"; font.pixelSize: 18; font.weight: Font.Black; font.italic: true; font.letterSpacing: 2
                    }
                }

                Repeater {
                    model: [
                        { id: "apps",    label: "APPS" },
                        { id: "windows", label: "PALACES (WINDOWS)" }
                    ]
                    delegate: Item {
                        property bool active: navWin.mode === modelData.id
                        width: modelData.id === "apps" ? 110 : 200
                        height: 38
                        anchors.verticalCenter: parent.verticalCenter
                        Wid.ComicShape {
                            anchors.fill: parent
                            points: [[0.06, 0.06], [0.98, 0.02], [0.94, 0.94], [0.02, 0.98]]
                            fillColor: active ? "#f7c948" : "#161419"
                            borderColor: "#fafafa"; shadowColor: active ? "#e60012" : "transparent"; borderWidth: 2
                        }
                        Text {
                            anchors.centerIn: parent; text: modelData.label
                            color: active ? "#08080a" : "#fafafa"
                            font.family: "Open Sans"; font.pixelSize: 12; font.weight: Font.Black; font.italic: true
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                navWin.mode = modelData.id
                                if (modelData.id === "windows") P5R.refreshWindows()
                                else P5R.refreshApps()
                                navWin.currentIdx = 0
                                navWin.rebuildList()
                                appList.contentY = 0
                                P5R.playSfx("snap")
                                searchBox.forceActiveFocus()
                            }
                        }
                    }
                }
            }

            // Live Match Count Indicator
            Text {
                anchors.top: parent.top; anchors.topMargin: 34
                anchors.right: parent.right; anchors.rightMargin: 32
                text: navWin.filtered.length + (navWin.mode === "windows" ? " PALACES" : " APPS")
                color: "#f7c948"
                font.family: "MesloLGL Nerd Font Mono"; font.pixelSize: 11; font.weight: Font.Bold
            }

            // Search Input Box (Ransom-Note Crimson Accent)
            Item {
                anchors.top: parent.top; anchors.topMargin: 78
                anchors.left: parent.left; anchors.leftMargin: 28
                anchors.right: parent.right; anchors.rightMargin: 28
                height: 52

                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.01, 0.08], [0.99, 0.02], [0.98, 0.94], [0.00, 0.98]]
                    fillColor: "#141218"; borderColor: "#fafafa"; shadowColor: "#e60012"; borderWidth: 2.2
                    accentStripe: "#e60012"
                }

                TextInput {
                    id: searchBox
                    anchors.fill: parent
                    anchors.leftMargin: 24; anchors.rightMargin: 20
                    color: "#fafafa"
                    selectionColor: "#e60012"
                    font.family: "Open Sans"; font.pixelSize: 18; font.weight: Font.Bold
                    verticalAlignment: TextInput.AlignVCenter
                    onTextChanged: {
                        navWin.query = text
                        navWin.currentIdx = 0
                        navWin.rebuildList()
                        appList.contentY = 0
                    }
                    Keys.onEscapePressed: navWin.closeOverlay()
                    Keys.onReturnPressed: navWin.activateCurrent()
                    Keys.onEnterPressed: navWin.activateCurrent()
                    Keys.onDownPressed: navWin.moveSelection(1)
                    Keys.onUpPressed: navWin.moveSelection(-1)
                    Keys.onPressed: function(ev) {
                        if (ev.key === Qt.Key_PageDown) {
                            navWin.moveSelection(6)
                            ev.accepted = true
                        } else if (ev.key === Qt.Key_PageUp) {
                            navWin.moveSelection(-6)
                            ev.accepted = true
                        }
                    }
                    Keys.onTabPressed: {
                        navWin.mode = (navWin.mode === "apps") ? "windows" : "apps"
                        if (navWin.mode === "windows") P5R.refreshWindows()
                        else P5R.refreshApps()
                        navWin.currentIdx = 0
                        navWin.rebuildList()
                        appList.contentY = 0
                        P5R.playSfx("snap")
                    }
                }

                Text {
                    visible: searchBox.text.length === 0
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left; anchors.leftMargin: 24
                    text: navWin.mode === "windows" ? "ENTER TARGET WINDOW..." : "SEARCH APPS (E.G. SOBER, ZEN, KITTY)..."
                    color: "#7c727a"; font.family: "Open Sans"; font.pixelSize: 15; font.italic: true
                }
            }

            // Scrollable Slanted Comic Result ListView (Wheel + Trackpad + Keys + Crimson Scrollbar)
            Item {
                anchors.top: parent.top; anchors.topMargin: 146
                anchors.bottom: parent.bottom; anchors.bottomMargin: 48
                anchors.left: parent.left; anchors.leftMargin: 28
                anchors.right: parent.right; anchors.rightMargin: 28

                ListView {
                    id: appList
                    anchors.fill: parent
                    anchors.rightMargin: 12
                    clip: true
                    spacing: 6
                    boundsBehavior: Flickable.StopAtBounds
                    flickDeceleration: 3200
                    maximumFlickVelocity: 2500
                    model: navWin.filtered

                    WheelHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onWheel: function(ev) {
                            var step = (ev.angleDelta.y > 0) ? -96 : 96
                            var maxY = Math.max(0, appList.contentHeight - appList.height)
                            appList.contentY = Math.max(0, Math.min(maxY, appList.contentY + step))
                        }
                    }

                    delegate: Item {
                        property bool sel: index === navWin.currentIdx
                        width: appList.width
                        height: 44

                        Wid.ComicShape {
                            anchors.fill: parent
                            points: sel
                                ? [[0.02, 0.04], [0.99, 0.00], [0.97, 0.96], [0.00, 1.00]]
                                : [[0.01, 0.08], [0.98, 0.06], [0.99, 0.94], [0.02, 0.96]]
                            fillColor: sel ? "#e60012" : "#121015"
                            borderColor: sel ? "#f7c948" : "#3a3138"
                            shadowColor: sel ? "#fafafa" : "transparent"
                            borderWidth: sel ? 2.2 : 1.2
                            shadowDx: 3; shadowDy: 3
                        }

                        Row {
                            anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 18
                            spacing: 12
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: navWin.mode === "windows" ? (modelData.workspace + "·" + (modelData.palace || "WS")) : (sel ? "★" : "▸")
                                color: sel ? "#f7c948" : "#e60012"
                                font.family: "Open Sans"; font.pixelSize: 11; font.weight: Font.Black; font.italic: true
                                width: navWin.mode === "windows" ? 96 : 18
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: navWin.mode === "windows" ? modelData.title : modelData.name
                                color: "#fafafa"
                                font.family: "Open Sans"; font.pixelSize: 14; font.weight: sel ? Font.Black : Font.Bold
                                elide: Text.ElideRight
                                width: parent.width * 0.48
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: navWin.mode === "windows" ? modelData.cls : (modelData.comment || modelData.genericName || modelData.category || "")
                                color: sel ? "#fafafa" : "#968b93"
                                font.family: "Open Sans"; font.pixelSize: 11; font.italic: true
                                elide: Text.ElideRight
                                width: parent.width * 0.36
                            }
                        }

                        MouseArea {
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onEntered: navWin.currentIdx = index
                            onClicked: { navWin.currentIdx = index; navWin.activateCurrent() }
                            onWheel: function(w) {
                                var step = (w.angleDelta.y > 0) ? -96 : 96
                                var maxY = Math.max(0, appList.contentHeight - appList.height)
                                appList.contentY = Math.max(0, Math.min(maxY, appList.contentY + step))
                            }
                        }
                    }
                }

                // P5R Crimson Scrollbar Indicator
                Rectangle {
                    visible: appList.contentHeight > appList.height
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: 6
                    color: "#1b161d"
                    Rectangle {
                        width: parent.width
                        height: Math.max(28, parent.height * (appList.height / Math.max(1, appList.contentHeight)))
                        y: (parent.height - height) * (appList.contentY / Math.max(1, appList.contentHeight - appList.height))
                        color: "#e60012"
                        border.color: "#f7c948"
                        border.width: 1
                    }
                }

                Text {
                    visible: navWin.filtered.length === 0
                    anchors.centerIn: parent
                    text: "NO TARGETS FOUND IN METAVERSE"
                    color: "#968b93"
                    font.family: "Open Sans"; font.pixelSize: 14; font.weight: Font.Bold; font.italic: true
                }
            }

            // Bottom Hint Strip
            Text {
                anchors.bottom: parent.bottom; anchors.bottomMargin: 22
                anchors.left: parent.left; anchors.leftMargin: 32
                text: "SCROLL / ↑↓ NAVIGATE  ·  PGUP/PGDN JUMP  ·  TAB SWITCH MODE  ·  ENTER LAUNCH  ·  ESC CLOSE"
                color: "#8f838b"
                font.family: "MesloLGL Nerd Font Mono"; font.pixelSize: 10; font.weight: Font.Bold
            }
        }
    }
}
