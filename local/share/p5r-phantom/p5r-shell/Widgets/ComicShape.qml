import QtQuick

// Reusable non-rectangular Persona 5 Royal comic cutout polygon painted on demand (0% idle CPU)
Canvas {
    id: root

    // Normalized [0..1] polygon points: [[x0,y0], [x1,y1], ...]
    property var points: [[0.06, 0.08], [0.98, 0.02], [0.94, 0.92], [0.02, 0.98]]
    property color fillColor: "#0a0a0c"
    property color borderColor: "#fafafa"
    property color shadowColor: "#e60012"
    property real borderWidth: 2.2
    property real shadowDx: 3.5
    property real shadowDy: 3.5
    property bool halftone: false
    property color accentStripe: "transparent"

    onPointsChanged: requestPaint()
    onFillColorChanged: requestPaint()
    onBorderColorChanged: requestPaint()
    onShadowColorChanged: requestPaint()
    onBorderWidthChanged: requestPaint()
    onHalftoneChanged: requestPaint()
    onAccentStripeChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    function tracePoly(ctx, dx, dy, w, h) {
        if (!points || points.length < 3) return
        ctx.beginPath()
        for (var i = 0; i < points.length; i++) {
            var px = points[i][0] * w + dx
            var py = points[i][1] * h + dy
            if (i === 0) ctx.moveTo(px, py)
            else ctx.lineTo(px, py)
        }
        ctx.closePath()
    }

    onPaint: {
        var ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)
        if (width < 4 || height < 4 || !points || points.length < 3) return

        var padR = Math.max(0, shadowDx) + borderWidth + 2
        var padB = Math.max(0, shadowDy) + borderWidth + 2
        var padL = Math.max(0, -shadowDx) + borderWidth + 2
        var padT = Math.max(0, -shadowDy) + borderWidth + 2
        var w = Math.max(2, width - padL - padR)
        var h = Math.max(2, height - padT - padB)

        // Hard comic offset shadow
        if (shadowColor.a > 0) {
            ctx.save()
            tracePoly(ctx, padL + shadowDx, padT + shadowDy, w, h)
            ctx.fillStyle = shadowColor
            ctx.fill()
            ctx.restore()
        }

        // Main polygon body
        ctx.save()
        tracePoly(ctx, padL, padT, w, h)
        ctx.fillStyle = fillColor
        ctx.fill()

        if (halftone || accentStripe.a > 0) {
            ctx.clip()
            if (halftone) {
                ctx.fillStyle = "rgba(250, 250, 250, 0.08)"
                for (var y = padT + 4; y < padT + h; y += 7) {
                    var rowOff = ((Math.floor(y / 7)) % 2) * 3.5
                    for (var x = padL + 3 + rowOff; x < padL + w; x += 7) {
                        ctx.beginPath()
                        ctx.arc(x, y, 1.25, 0, Math.PI * 2)
                        ctx.fill()
                    }
                }
            }
            if (accentStripe.a > 0) {
                ctx.fillStyle = accentStripe
                ctx.beginPath()
                ctx.moveTo(padL, padT)
                ctx.lineTo(padL + 10, padT)
                ctx.lineTo(padL + 5, padT + h)
                ctx.lineTo(padL - 2, padT + h)
                ctx.closePath()
                ctx.fill()
            }
        }
        ctx.restore()

        // Crisp comic cutout outline
        if (borderWidth > 0 && borderColor.a > 0) {
            ctx.save()
            tracePoly(ctx, padL, padT, w, h)
            ctx.lineWidth = borderWidth
            ctx.lineJoin = "miter"
            ctx.strokeStyle = borderColor
            ctx.stroke()
            ctx.restore()
        }
    }
}
