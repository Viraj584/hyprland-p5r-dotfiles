import QtQuick
import P5R 1.0
import "../Widgets" as Wid

LayerWindow {
    id: calWin

    layer: 3 // OVERLAY
    namespaceName: "p5r-phantom-calendar"
    anchorTop: true; anchorBottom: true; anchorLeft: true; anchorRight: true
    exclusiveZone: -1
    keyboardInteractivity: visible ? 1 : 0
    visible: false

    property int viewYear: new Date().getFullYear()
    property int viewMonth: new Date().getMonth() // 0..11
    property var today: new Date()
    property real reveal: 0.0

    function openOverlay() {
        today = new Date()
        viewYear = today.getFullYear()
        viewMonth = today.getMonth()
        deadlineNameInput.text = P5R.deadlineTitle
        deadlineDateInput.text = P5R.deadlineDate
        visible = true
        P5R.playSfx("slash")
        reveal = 0.0
        openAnim.restart()
        rootFocus.forceActiveFocus()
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

    function stepMonth(delta) {
        P5R.playSfx("snap")
        var m = viewMonth + delta
        if (m < 0) { viewMonth = 11; viewYear -= 1 }
        else if (m > 11) { viewMonth = 0; viewYear += 1 }
        else { viewMonth = m }
    }

    function daysModel() {
        var first = new Date(viewYear, viewMonth, 1)
        var startDow = first.getDay() // 0 = Sun
        var daysInMonth = new Date(viewYear, viewMonth + 1, 0).getDate()
        var arr = []
        for (var i = 0; i < startDow; i++) arr.push({ day: 0, isToday: false, isDeadline: false, dow: i })
        var dlParts = P5R.deadlineDate.split("-")
        var dlY = dlParts.length === 3 ? parseInt(dlParts[0]) : -1
        var dlM = dlParts.length === 3 ? parseInt(dlParts[1]) - 1 : -1
        var dlD = dlParts.length === 3 ? parseInt(dlParts[2]) : -1
        for (var d = 1; d <= daysInMonth; d++) {
            var isT = (viewYear === today.getFullYear() && viewMonth === today.getMonth() && d === today.getDate())
            var isDl = (viewYear === dlY && viewMonth === dlM && d === dlD)
            arr.push({ day: d, isToday: isT, isDeadline: isDl, dow: (startDow + d - 1) % 7 })
        }
        return arr
    }

    property var monthNames: ["JANUARY","FEBRUARY","MARCH","APRIL","MAY","JUNE","JULY","AUGUST","SEPTEMBER","OCTOBER","NOVEMBER","DECEMBER"]

    NumberAnimation {
        id: openAnim
        target: calWin
        property: "reveal"
        from: 0.0; to: 1.0
        duration: 240
        easing.type: Easing.OutExpo
    }

    Item {
        id: rootFocus
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: calWin.closeOverlay()
        Keys.onLeftPressed: calWin.stepMonth(-1)
        Keys.onRightPressed: calWin.stepMonth(1)

        // Backdrop scrim + diagonal P5R crimson/black slash wipe
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0.03, 0.02, 0.04, 0.86 * calWin.reveal)
            MouseArea { anchors.fill: parent; onClicked: calWin.closeOverlay() }
        }

        // Diagonal sweeping crimson comic speed-stripe
        Canvas {
            anchors.fill: parent
            opacity: calWin.reveal
            onPaint: {
                var ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                ctx.beginPath()
                ctx.moveTo(0, height * 0.12); ctx.lineTo(width, 0)
                ctx.lineTo(width, height * 0.24); ctx.lineTo(0, height * 0.36)
                ctx.closePath()
                ctx.fillStyle = "rgba(230, 0, 18, 0.22)"; ctx.fill()

                ctx.beginPath()
                ctx.moveTo(0, height * 0.78); ctx.lineTo(width, height * 0.62)
                ctx.lineTo(width, height * 0.72); ctx.lineTo(0, height * 0.88)
                ctx.closePath()
                ctx.fillStyle = "rgba(230, 0, 92, 0.18)"; ctx.fill()
            }
        }

        // Main Skewed Persona 5 Royal Calendar Card
        Item {
            id: calPanel
            width: Math.min(parent.width - 80, 1060)
            height: Math.min(parent.height - 80, 720)
            anchors.centerIn: parent
            scale: 0.86 + 0.14 * calWin.reveal
            opacity: calWin.reveal

            MouseArea { anchors.fill: parent } // swallow backdrop clicks

            // Outer comic polygon panel
            Wid.ComicShape {
                anchors.fill: parent
                points: [[0.02, 0.03], [0.99, 0.00], [0.98, 0.97], [0.00, 1.00]]
                fillColor: "#0a0a0c"
                borderColor: "#fafafa"
                shadowColor: "#e60012"
                borderWidth: 3.5
                shadowDx: 10; shadowDy: 10
                halftone: true
            }

            // Header Ribbon: Month / Year + Navigation + Close
            Item {
                anchors.top: parent.top; anchors.topMargin: 24
                anchors.left: parent.left; anchors.leftMargin: 36
                anchors.right: parent.right; anchors.rightMargin: 36
                height: 76

                Row {
                    anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                    spacing: 14

                    // Month/Year tilted crimson slab
                    Item {
                        width: 390; height: 64; rotation: -2.2
                        Wid.ComicShape {
                            anchors.fill: parent
                            points: [[0.02, 0.10], [0.99, 0.02], [0.96, 0.92], [0.00, 0.98]]
                            fillColor: "#e60012"; borderColor: "#fafafa"; shadowColor: "#f7c948"; borderWidth: 2.5
                        }
                        Text {
                            anchors.centerIn: parent
                            text: calWin.monthNames[calWin.viewMonth] + "  " + calWin.viewYear
                            color: "#fafafa"
                            font.family: "Open Sans"; font.pixelSize: 28; font.weight: Font.Black; font.italic: true; font.letterSpacing: 2.2
                        }
                    }

                    // Prev / Today / Next jagged buttons
                    Repeater {
                        model: [
                            { label: "◀", act: -1 },
                            { label: "TODAY", act: 0 },
                            { label: "▶", act: 1 }
                        ]
                        delegate: Item {
                            width: modelData.act === 0 ? 96 : 48
                            height: 44
                            anchors.verticalCenter: parent.verticalCenter
                            Wid.ComicShape {
                                anchors.fill: parent
                                points: [[0.08, 0.06], [0.96, 0.02], [0.92, 0.94], [0.04, 0.98]]
                                fillColor: navM.containsMouse ? "#f7c948" : "#161419"
                                borderColor: "#fafafa"; shadowColor: "#e60012"; borderWidth: 2
                            }
                            Text {
                                anchors.centerIn: parent; text: modelData.label
                                color: navM.containsMouse ? "#08080a" : "#fafafa"
                                font.family: "Open Sans"; font.pixelSize: 13; font.weight: Font.Black; font.italic: true
                            }
                            MouseArea {
                                id: navM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.act === 0) {
                                        calWin.viewYear = calWin.today.getFullYear()
                                        calWin.viewMonth = calWin.today.getMonth()
                                        P5R.playSfx("snap")
                                    } else calWin.stepMonth(modelData.act)
                                }
                            }
                        }
                    }
                }

                // Close ESC Badge
                Item {
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    width: 112; height: 44
                    Wid.ComicShape {
                        anchors.fill: parent
                        points: [[0.06, 0.04], [0.98, 0.12], [0.94, 0.96], [0.02, 0.88]]
                        fillColor: escM.containsMouse ? "#e60012" : "#08080a"
                        borderColor: "#fafafa"; shadowColor: "#e60012"; borderWidth: 2
                    }
                    Text {
                        anchors.centerIn: parent; text: "ESC  ✕"
                        color: "#fafafa"; font.family: "Open Sans"; font.pixelSize: 13; font.weight: Font.Black; font.italic: true
                    }
                    MouseArea {
                        id: escM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: calWin.closeOverlay()
                    }
                }
            }

            // Weekday Header Row
            Row {
                id: dowRow
                anchors.top: parent.top; anchors.topMargin: 114
                anchors.left: parent.left; anchors.leftMargin: 38
                anchors.right: parent.right; anchors.rightMargin: 38
                spacing: 8
                Repeater {
                    model: ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]
                    delegate: Item {
                        width: (dowRow.width - 48) / 7
                        height: 34
                        Wid.ComicShape {
                            anchors.fill: parent
                            points: [[0.06, 0.04], [0.98, 0.08], [0.94, 0.96], [0.02, 0.92]]
                            fillColor: (index === 0 || index === 6) ? "#e60012" : "#18141c"
                            borderColor: "#fafafa"; shadowColor: "transparent"; borderWidth: 1.5
                        }
                        Text {
                            anchors.centerIn: parent; text: modelData
                            color: (index === 0 || index === 6) ? "#fafafa" : "#f7c948"
                            font.family: "Open Sans"; font.pixelSize: 13; font.weight: Font.Black; font.italic: true; font.letterSpacing: 1.5
                        }
                    }
                }
            }

            // Skewed Persona 5 Comic Calendar Grid
            Grid {
                id: dayGrid
                anchors.top: dowRow.bottom; anchors.topMargin: 10
                anchors.left: parent.left; anchors.leftMargin: 38
                anchors.right: parent.right; anchors.rightMargin: 38
                columns: 7
                spacing: 8

                Repeater {
                    model: calWin.daysModel()
                    delegate: Item {
                        width: (dayGrid.width - 48) / 7
                        height: 68
                        visible: true

                        Wid.ComicShape {
                            visible: modelData.day > 0
                            anchors.fill: parent
                            points: modelData.isToday
                                ? [[0.06, 0.02], [0.98, 0.08], [0.94, 0.98], [0.02, 0.90]]
                                : ((index % 2 === 0)
                                    ? [[0.04, 0.06], [0.96, 0.02], [0.94, 0.94], [0.02, 0.98]]
                                    : [[0.02, 0.02], [0.98, 0.06], [0.96, 0.98], [0.04, 0.94]])
                            fillColor: modelData.isToday ? "#e60012" : (modelData.isDeadline ? "#e6005c" : (cellM.containsMouse ? "#241920" : "#121015"))
                            borderColor: modelData.isToday ? "#f7c948" : (modelData.isDeadline ? "#fafafa" : "#453b42")
                            shadowColor: modelData.isToday ? "#fafafa" : (modelData.isDeadline ? "#f7c948" : "transparent")
                            borderWidth: (modelData.isToday || modelData.isDeadline) ? 2.5 : 1.4
                            shadowDx: 3; shadowDy: 3
                        }

                        Text {
                            visible: modelData.day > 0
                            anchors.top: parent.top; anchors.topMargin: 8
                            anchors.left: parent.left; anchors.leftMargin: 12
                            text: String(modelData.day)
                            color: modelData.isToday ? "#fafafa" : ((modelData.dow === 0 || modelData.dow === 6) ? "#ff5a6c" : "#fafafa")
                            font.family: "Open Sans"; font.pixelSize: 22; font.weight: Font.Black; font.italic: true
                        }

                        Text {
                            visible: modelData.day > 0 && (modelData.isToday || modelData.isDeadline)
                            anchors.bottom: parent.bottom; anchors.bottomMargin: 8
                            anchors.right: parent.right; anchors.rightMargin: 14
                            text: modelData.isToday ? "★ TODAY" : "✦ HEIST"
                            color: "#f7c948"
                            font.family: "Open Sans"; font.pixelSize: 10; font.weight: Font.Black; font.italic: true
                        }

                        MouseArea {
                            id: cellM; anchors.fill: parent; enabled: modelData.day > 0; hoverEnabled: true; cursorShape: modelData.day > 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                // Click any day to set it as your Calling Card deadline date!
                                var mm = String(calWin.viewMonth + 1).padStart(2, "0")
                                var dd = String(modelData.day).padStart(2, "0")
                                deadlineDateInput.text = calWin.viewYear + "-" + mm + "-" + dd
                                P5R.setDeadline(deadlineNameInput.text, deadlineDateInput.text)
                            }
                        }
                    }
                }
            }

            // Bottom Bonus Idea C: Calling Card Mission Deadline Editor Strip
            Item {
                anchors.bottom: parent.bottom; anchors.bottomMargin: 22
                anchors.left: parent.left; anchors.leftMargin: 38
                anchors.right: parent.right; anchors.rightMargin: 38
                height: 68

                Wid.ComicShape {
                    anchors.fill: parent
                    points: [[0.01, 0.08], [0.99, 0.02], [0.98, 0.94], [0.00, 0.98]]
                    fillColor: "#141017"; borderColor: "#f7c948"; shadowColor: "#e60012"; borderWidth: 2
                }

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left; anchors.leftMargin: 18
                    spacing: 12

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "CALLING CARD DEADLINE:"
                        color: "#f7c948"
                        font.family: "Open Sans"; font.pixelSize: 12; font.weight: Font.Black; font.italic: true
                    }

                    Rectangle {
                        width: 260; height: 36; color: "#08080a"; border.color: "#fafafa"; border.width: 1.5
                        anchors.verticalCenter: parent.verticalCenter
                        TextInput {
                            id: deadlineNameInput
                            anchors.fill: parent; anchors.margins: 8
                            color: "#fafafa"; selectionColor: "#e60012"
                            font.family: "Open Sans"; font.pixelSize: 13; font.weight: Font.Bold
                            verticalAlignment: TextInput.AlignVCenter
                            onAccepted: P5R.setDeadline(deadlineNameInput.text, deadlineDateInput.text)
                        }
                    }

                    Rectangle {
                        width: 130; height: 36; color: "#08080a"; border.color: "#fafafa"; border.width: 1.5
                        anchors.verticalCenter: parent.verticalCenter
                        TextInput {
                            id: deadlineDateInput
                            anchors.fill: parent; anchors.margins: 8
                            color: "#f7c948"; selectionColor: "#e60012"
                            font.family: "MesloLGL Nerd Font Mono"; font.pixelSize: 13; font.weight: Font.Bold
                            verticalAlignment: TextInput.AlignVCenter
                            onAccepted: P5R.setDeadline(deadlineNameInput.text, deadlineDateInput.text)
                        }
                    }

                    Item {
                        width: 130; height: 38; anchors.verticalCenter: parent.verticalCenter
                        Wid.ComicShape {
                            anchors.fill: parent
                            points: [[0.06, 0.04], [0.98, 0.10], [0.94, 0.96], [0.02, 0.90]]
                            fillColor: saveM.containsMouse ? "#f7c948" : "#e60012"
                            borderColor: "#fafafa"; shadowColor: "#08080a"; borderWidth: 2
                        }
                        Text {
                            anchors.centerIn: parent; text: "SEND CARD"
                            color: saveM.containsMouse ? "#08080a" : "#fafafa"
                            font.family: "Open Sans"; font.pixelSize: 12; font.weight: Font.Black; font.italic: true
                        }
                        MouseArea {
                            id: saveM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: P5R.setDeadline(deadlineNameInput.text, deadlineDateInput.text)
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "(or click any date above)"
                        color: "#9a8f96"; font.family: "Open Sans"; font.pixelSize: 11; font.italic: true
                    }
                }
            }
        }
    }
}
