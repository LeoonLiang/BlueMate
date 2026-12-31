import AppKit

enum BlueMateIcon {
    /// 自绘蓝牙符文（竖线 + 右上/右下尖角 + 左侧交叉臂），模板图，尺寸对齐系统菜单栏蓝牙图标
    static func make() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            drawRune(in: ctx, center: CGPoint(x: size.width / 2, y: size.height / 2), scale: 1, color: NSColor.black.cgColor)
            return true
        }
        image.isTemplate = true
        return image
    }

    /// 带蓝牙符文的彩色圆形图标，供系统确认弹窗等需要应用图标的位置使用
    static func appIcon(size: CGFloat = 128) -> NSImage {
        let canvas = NSSize(width: size, height: size)
        return NSImage(size: canvas, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let inset = size * 0.055
            let circle = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
            ctx.saveGState()
            ctx.addEllipse(in: circle)
            ctx.clip()
            let accent = NSColor.controlAccentColor
            let darker = accent.blended(withFraction: 0.25, of: .black) ?? accent
            let colors = [accent.cgColor, darker.cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
                ctx.drawLinearGradient(gradient,
                                       start: CGPoint(x: size / 2, y: size),
                                       end: CGPoint(x: size / 2, y: 0),
                                       options: [])
            }
            ctx.restoreGState()
            drawRune(in: ctx, center: CGPoint(x: size / 2, y: size / 2), scale: size / 18 * 0.72, color: NSColor.white.cgColor)
            return true
        }
    }

    private static func drawRune(in ctx: CGContext, center: CGPoint, scale: CGFloat, color: CGColor) {
        let h: CGFloat = 13.0
        let w: CGFloat = 3.5
        let lineWidth: CGFloat = 1.5
        let arm = h * 0.23

        ctx.saveGState()
        ctx.translateBy(x: center.x, y: center.y)
        ctx.scaleBy(x: scale, y: scale)
        ctx.setStrokeColor(color)
        ctx.setLineWidth(lineWidth)
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)

        let top = CGPoint(x: 0, y: h / 2)
        let bottom = CGPoint(x: 0, y: -h / 2)
        let upperRight = CGPoint(x: w, y: arm)
        let lowerRight = CGPoint(x: w, y: -arm)
        let upperLeft = CGPoint(x: -w, y: arm)
        let lowerLeft = CGPoint(x: -w, y: -arm)

        ctx.move(to: top)
        ctx.addLine(to: bottom)

        ctx.move(to: top)
        ctx.addLine(to: upperRight)
        ctx.addLine(to: lowerLeft)

        ctx.move(to: bottom)
        ctx.addLine(to: lowerRight)
        ctx.addLine(to: upperLeft)

        ctx.strokePath()
        ctx.restoreGState()
    }
}
