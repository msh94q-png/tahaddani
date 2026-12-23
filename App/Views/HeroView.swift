import SwiftUI

/// Two players in ghutra and agal facing off, with a lightning bolt between them.
/// Drawn in a 340x180 box (the same drawing as the web version) and scaled to fit.
struct HeroView: View {
    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width / 340, size.height / 180)
            ctx.translateBy(x: (size.width - 340 * s) / 2, y: (size.height - 180 * s) / 2)
            ctx.scaleBy(x: s, y: s)

            var bolt = Path()
            bolt.addLines([CGPoint(x: 170, y: 18), CGPoint(x: 150, y: 92), CGPoint(x: 172, y: 92), CGPoint(x: 156, y: 164),
                           CGPoint(x: 196, y: 76), CGPoint(x: 174, y: 76), CGPoint(x: 190, y: 18)])
            bolt.closeSubpath()
            ctx.fill(bolt, with: .color(.gold.opacity(0.9)))

            Self.head(ctx, x: 78, bg: .coral, cloth: .white)
            Self.head(ctx, x: 262, bg: .sky, cloth: Color(hex: 0xE63946))

            let label = Text("ضد").font(.system(size: 40, weight: .black, design: .rounded))
            ctx.draw(label.foregroundColor(.bg), at: CGPoint(x: 171, y: 99))
            ctx.draw(label.foregroundColor(.gold), at: CGPoint(x: 170, y: 97))
        }
        .aspectRatio(340 / 180, contentMode: .fit)
        .accessibilityLabel("لاعبين متقابلين في تحدي")
    }

    static func head(_ ctx: GraphicsContext, x: CGFloat, bg: Color, cloth: Color) {
        func p(_ dx: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x + dx, y: y) }
        ctx.fill(Path(ellipseIn: CGRect(x: x - 64, y: 32, width: 128, height: 128)), with: .color(bg))

        var ghutra = Path()
        ghutra.move(to: p(-44, 146))
        ghutra.addQuadCurve(to: p(0, 52), control: p(-50, 50))
        ghutra.addQuadCurve(to: p(44, 146), control: p(50, 50))
        ghutra.addLine(to: p(28, 146))
        ghutra.addQuadCurve(to: p(0, 92), control: p(24, 94))
        ghutra.addQuadCurve(to: p(-28, 146), control: p(-24, 94))
        ghutra.closeSubpath()
        ctx.fill(ghutra, with: .color(cloth))

        ctx.fill(Path(ellipseIn: CGRect(x: x - 26, y: 82, width: 52, height: 52)), with: .color(Color(hex: 0xE9B98F)))

        var brow = Path()
        brow.move(to: p(-27, 104))
        brow.addQuadCurve(to: p(27, 104), control: p(0, 86))
        brow.addLine(to: p(27, 80))
        brow.addLine(to: p(-27, 80))
        brow.closeSubpath()
        ctx.fill(brow, with: .color(cloth))

        ctx.stroke(Path(ellipseIn: CGRect(x: x - 31, y: 66, width: 62, height: 18)), with: .color(Color(hex: 0x1B1B1B)), lineWidth: 7)

        let eye = Color(hex: 0x2A1A10)
        ctx.fill(Path(ellipseIn: CGRect(x: x - 12.4, y: 104.6, width: 6.8, height: 6.8)), with: .color(eye))
        ctx.fill(Path(ellipseIn: CGRect(x: x + 5.6, y: 104.6, width: 6.8, height: 6.8)), with: .color(eye))
        var smile = Path()
        smile.move(to: p(-9, 119))
        smile.addQuadCurve(to: p(9, 119), control: p(0, 126))
        ctx.stroke(smile, with: .color(eye), style: StrokeStyle(lineWidth: 3, lineCap: .round))
    }
}
