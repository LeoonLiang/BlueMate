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

    /// 蓝色圆角方块 + 白色蓝牙符文，与 Resources/AppIcon.icns 同源，供关于页与系统确认弹窗使用
    static func appIcon(size: CGFloat = 128) -> NSImage {
        NSImage(size: NSSize(width: size, height: size), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            drawAppIcon(in: ctx, size: size)
            return true
        }
    }

    /// 渲染 PNG，供 scripts/render-app-icon.sh 打包 AppIcon.icns
    static func appIconPNGData(size: Int = 1024) -> Data? {
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
              let context = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        drawAppIcon(in: context.cgContext, size: CGFloat(size))
        return rep.representation(using: .png, properties: [:])
    }

    private static func drawAppIcon(in ctx: CGContext, size: CGFloat) {
        let unit = size / 1024
        let body = CGRect(x: 100 * unit, y: 100 * unit, width: 824 * unit, height: 824 * unit)
        let radius = 186 * unit
        let bodyPath = CGPath(roundedRect: body, cornerWidth: radius, cornerHeight: radius, transform: nil)

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -18 * unit), blur: 32 * unit,
                      color: NSColor.black.withAlphaComponent(0.28).cgColor)
        ctx.addPath(bodyPath)
        ctx.setFillColor(NSColor(srgbRed: 0.07, green: 0.42, blue: 0.94, alpha: 1).cgColor)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.addPath(bodyPath)
        ctx.clip()
        let space = CGColorSpaceCreateDeviceRGB()
        if let gradient = CGGradient(colorsSpace: space, colors: [
            NSColor(srgbRed: 0.30, green: 0.66, blue: 1.00, alpha: 1).cgColor,
            NSColor(srgbRed: 0.05, green: 0.37, blue: 0.90, alpha: 1).cgColor,
            NSColor(srgbRed: 0.02, green: 0.26, blue: 0.78, alpha: 1).cgColor
        ] as CFArray, locations: [0, 0.55, 1]) {
            ctx.drawLinearGradient(gradient,
                                   start: CGPoint(x: body.midX, y: body.maxY),
                                   end: CGPoint(x: body.midX, y: body.minY),
                                   options: [])
        }
        let glowCenter = CGPoint(x: body.midX, y: body.maxY - 60 * unit)
        if let glow = CGGradient(colorsSpace: space, colors: [
            NSColor.white.withAlphaComponent(0.24).cgColor,
            NSColor.white.withAlphaComponent(0).cgColor
        ] as CFArray, locations: [0, 1]) {
            ctx.drawRadialGradient(glow, startCenter: glowCenter, startRadius: 0,
                                   endCenter: glowCenter, endRadius: body.width * 0.72, options: [])
        }
        ctx.addPath(bodyPath)
        ctx.setLineWidth(6 * unit)
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.22).cgColor)
        ctx.strokePath()
        ctx.restoreGState()

        let runeScale = body.height * 0.54 / 13
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -8 * unit), blur: 16 * unit,
                      color: NSColor.black.withAlphaComponent(0.22).cgColor)
        drawRune(in: ctx, center: CGPoint(x: body.midX, y: body.midY), scale: runeScale,
                 color: NSColor.white.cgColor, lineWidth: 1.62)
        ctx.restoreGState()
    }

    private static func drawRune(in ctx: CGContext, center: CGPoint, scale: CGFloat, color: CGColor, lineWidth: CGFloat = 1.5) {
        let h: CGFloat = 13.0
        let w: CGFloat = 3.5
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
