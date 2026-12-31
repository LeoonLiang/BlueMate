import AppKit

enum BlueMateIcon {
    /// 自绘蓝牙符文（竖线 + 右上/右下尖角 + 左侧交叉臂），模板图，尺寸对齐系统菜单栏蓝牙图标
    static func make() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }

            let h: CGFloat = 13.0
            let w: CGFloat = 3.5
            let lineWidth: CGFloat = 1.5
            let cx = size.width / 2
            let midY = size.height / 2
            let arm = h * 0.23

            let top = CGPoint(x: cx, y: midY + h / 2)
            let bottom = CGPoint(x: cx, y: midY - h / 2)
            let upperRight = CGPoint(x: cx + w, y: midY + arm)
            let lowerRight = CGPoint(x: cx + w, y: midY - arm)
            let upperLeft = CGPoint(x: cx - w, y: midY + arm)
            let lowerLeft = CGPoint(x: cx - w, y: midY - arm)

            ctx.setStrokeColor(NSColor.black.cgColor)
            ctx.setLineWidth(lineWidth)
            ctx.setLineJoin(.round)
            ctx.setLineCap(.round)

            ctx.move(to: top)
            ctx.addLine(to: bottom)

            ctx.move(to: top)
            ctx.addLine(to: upperRight)
            ctx.addLine(to: lowerLeft)

            ctx.move(to: bottom)
            ctx.addLine(to: lowerRight)
            ctx.addLine(to: upperLeft)

            ctx.strokePath()
            return true
        }
        image.isTemplate = true
        return image
    }
}
