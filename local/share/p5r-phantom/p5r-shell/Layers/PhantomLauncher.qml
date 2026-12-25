import QtQuick
import P5R 1.0
import "../Widgets" as Wid

// Bonus Idea D: Persona 5 Royal Meta-Nav Quick Launcher & Palace Window Switcher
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
        var out = []
        for (var i = 0; i < src.length; i++) {
            var it = src[i]
            if (mode === "windows") {
                var hay = ((it.title || "") + " " + (it.cls || "")).toLowerCase()
                if (q === "" || hay.indexOf(q) !== -1) out.push(it)
            } else {
                var hayA = ((it.name || "") + " " + (it.comment || "") + " " + (it.category || "")).toLowerCase()
                if (q === "" || hayA.indexOf(q) !== -1) out.push(it)
            }
            if (out.length >= 9) break
        }
        filtered = out
        if (currentIdx >= filtered.length) currentIdx = 0
    }

    function openOverlay(targetMode) {
        mode = targetMode || "apps"
        query = ""
        searchBox.text = ""
        currentIdx = 0
        if (mode === "windows") P5R.refreshWindows()
        else P5R.refreshApps()
        rebuildList()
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
            width: Math.min(parent.width - 80, 760)
            height: Math.min(parent.height - 90, 620)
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
                                P5R.playSfx("snap")
                                searchBox.forceActiveFocus()
                            }
                        }
                    }
                }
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
                    }
                    Keys.onEscapePressed: navWin.closeOverlay()
                    Keys.onReturnPressed: navWin.activateCurrent()
                    Keys.onEnterPressed: navWin.activateCurrent()
                    Keys.onDownPressed: {
                        if (navWin.filtered.length > 0) {
                            navWin.currentIdx = (navWin.currentIdx + 1) % navWin.filtered.length
                            P5R.playSfx("snap")
                        }
                    }
                    Keys.onUpPressed: {
                        if (navWin.filtered.length > 0) {
                            navWin.currentIdx = (navWin.currentIdx - 1 + navWin.filtered.length) % navWin.filtered.length
                            P5R.playSfx("snap")
                        }
                    }
                    Keys.onTabPressed: {
                        navWin.mode = (navWin.mode === "apps") ? "windows" : "apps"
                        if (navWin.mode === "windows") P5R.refreshWindows()
                        else P5R.refreshApps()
                        navWin.currentIdx = 0
                        navWin.rebuildList()
                        P5R.playSfx("snap")
                    }
                }

                Text {
                    visible: searchBox.text.length === 0
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left; anchors.leftMargin: 24
                    text: navWin.mode === "windows" ? "ENTER TARGET WINDOW..." : "ENTER METAVERSE KEYWORD TO LAUNCH..."
                    color: "#7c727a"; font.family: "Open Sans"; font.pixelSize: 15; font.italic: true
                }
            }

            // Slanted Comic Result Rows
            Column {
                anchors.top: parent.top; anchors.topMargin: 146
                anchors.left: parent.left; anchors.leftMargin: 28
                anchors.right: parent.right; anchors.rightMargin: 28
                spacing: 6

                Repeater {
                    model: navWin.filtered
                    delegate: Item {
                        property bool sel: index === navWin.currentIdx
                        width: parent.width
                        height: 42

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
                                width: parent.width * 0.52
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: navWin.mode === "windows" ? modelData.cls : (modelData.comment || modelData.category || "")
                                color: sel ? "#fafafa" : "#968b93"
                                font.family: "Open Sans"; font.pixelSize: 11; font.italic: true
                                elide: Text.ElideRight
                                width: parent.width * 0.34
                            }
                        }

                        MouseArea {
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onEntered: navWin.currentIdx = index
                            onClicked: { navWin.currentIdx = index; navWin.activateCurrent() }
                        }
                    }
                }
            }
        }
    }
}
