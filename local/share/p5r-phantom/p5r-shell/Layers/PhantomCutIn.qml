import QtQuick
import P5R 1.0

// 100% Opaque, Strictly Clipped Persona 5 Royal Calling-Card Cut-In Flash Banner (Zero Bleed!)
LayerWindow {
    id: cutWin

    layer: 3 // OVERLAY
    namespaceName: "p5r-phantom-cutin"
    anchorTop: true; anchorLeft: true
    marginTop: 68
    marginLeft: 0
    implicitWidth: 580
    implicitHeight: 168
    exclusiveZone: -1
    keyboardInteractivity: 0
    inputPassThrough: true
    visible: false

    property string headline: "GET READY!!"
    property string subline: "PHANTOM SHIFT"
    property real slide: 0.0

    function trigger(head, sub) {
        headline = head || "GET READY!!"
        subline = sub || "PHANTOM THIEVES"
        visible = true
        hideTimer.stop()
        inAnim.stop()
        outAnim.stop()
        slide = 0.0
        inAnim.start()
        hideTimer.start()
    }

    NumberAnimation {
        id: inAnim; target: cutWin; property: "slide"
        from: 0.0; to: 1.0; duration: 165; easing.type: Easing.OutBack
    }
    NumberAnimation {
        id: outAnim; target: cutWin; property: "slide"
        from: 1.0; to: 0.0; duration: 175; easing.type: Easing.InCubic
        onFinished: cutWin.visible = false
    }
    Timer {
        id: hideTimer; interval: 950; repeat: false
        onTriggered: outAnim.start()
    }

    Item {
        anchors.fill: parent
        x: -560 * (1.0 - cutWin.slide)
        opacity: Math.min(1.0, cutWin.slide * 1.45)

        // Strictly clipped, 100% opaque tilted P5R Calling Card strip (painted in Canvas so image NEVER bleeds outside polygon!)
        Item {
            x: 8; y: 18; width: 530; height: 122; rotation: -3.2

            // Hard crimson offset shadow
            Rectangle {
                x: 8; y: 8; width: parent.width; height: parent.height
                color: "#e60012"
            }

            // Crisp stark-white outer frame + strictly clipped opaque inner graphic
            Rectangle {
                anchors.fill: parent
                color: "#08080a"
                border.color: "#fafafa"
                border.width: 3.5
                clip: true

                Image {
                    anchors.fill: parent
                    anchors.margins: 3.5
                    source: "file://" + P5R.themeDir + "/assets/cutin-banner.png"
                    fillMode: Image.PreserveAspectCrop
                    opacity: 1.0
                }

                // Bold Tilted Headline + Subline cleanly on matte-black left field
                Column {
                    anchors.left: parent.left; anchors.leftMargin: 24
                    anchors.verticalCenter: parent.verticalCenter
                    width: 325
                    spacing: 2

                    Rectangle {
                        width: subTxt.implicitWidth + 16; height: 20
                        color: "#e60012"
                        Text {
                            id: subTxt
                            anchors.centerIn: parent
                            text: cutWin.subline
                            color: "#fafafa"
                            font.family: "Open Sans"; font.pixelSize: 10; font.weight: Font.Black; font.letterSpacing: 2.0
                        }
                    }

                    Text {
                        text: cutWin.headline
                        color: "#fafafa"
                        width: parent.width
                        elide: Text.ElideRight
                        font.family: "Open Sans"; font.pixelSize: 28; font.weight: Font.Black; font.italic: true; font.letterSpacing: 1.4
                        style: Text.Outline; styleColor: "#08080a"
                    }
                }
            }
        }
    }
}
