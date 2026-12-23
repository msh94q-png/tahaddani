import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
    static let bg = Color(hex: 0x0D2B45)
    static let bg2 = Color(hex: 0x123A5C)
    static let card = Color(hex: 0x1A4A72)
    static let gold = Color(hex: 0xFFD27A)
    static let coral = Color(hex: 0xFF6B3D)
    static let sky = Color(hex: 0x3FB4FF)
    static let good = Color(hex: 0x27C26C)
    static let bad = Color(hex: 0xFF4D5E)
    static let muted = Color(hex: 0xB9CDE0)
    static let navyText = Color(hex: 0x10263B)
    static func player(_ i: Int) -> Color { i == 0 ? .coral : .sky }
}

extension Font {
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .black, design: .rounded) }
}

/// The chunky game button: a coloured slab with a darker lip that presses down.
struct SlabButtonStyle: ButtonStyle {
    var fill: Color = .gold
    var text: Color = .navyText
    var height: CGFloat = 58

    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed
        return configuration.label
            .font(.system(size: 18, weight: .heavy))
            .foregroundStyle(text)
            .frame(maxWidth: .infinity, minHeight: height)
            .padding(.horizontal, 14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(fill)
                    .shadow(color: .black.opacity(0.3), radius: 0, x: 0, y: down ? 1 : 5)
            )
            .offset(y: down ? 4 : 0)
            .animation(.easeOut(duration: 0.08), value: down)
    }
}

struct Backdrop: View {
    var body: some View {
        ZStack {
            Color.bg
            RadialGradient(colors: [Color(hex: 0x164A73), .bg], center: .top, startRadius: 0, endRadius: 520)
        }
        .ignoresSafeArea()
    }
}

struct Panel<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 12) { content }
            .frame(maxWidth: .infinity)
            .padding(20)
            .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct BackButton: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Label("رجوع", systemImage: "chevron.backward")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Color.muted)
                .frame(minHeight: 44)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
