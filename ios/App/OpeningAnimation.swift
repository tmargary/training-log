import SwiftUI

/// The icon coming together as the app starts: spirit, then soul, then the body around them.
/// Body is a solid ring, soul a soft one and spirit only light. A tap skips it.
struct OpeningAnimation: View {
    /// Also the colour of the launch screen (`LaunchBackground`), so that nothing flashes before this.
    static let background = Color(red: 0.071, green: 0.106, blue: 0.102)
    /// The side of the icon's 1024-unit canvas, in points.
    private static let side: CGFloat = 300

    let name: String
    let finished: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var spirit = false
    @State private var soul = false
    @State private var ring = false
    @State private var named = false

    var body: some View {
        ZStack {
            Self.background
            icon
            Text(name)
                .font(.system(size: 34, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .opacity(named ? 1 : 0)
                .offset(y: points(372) + 70 + (named || reduceMotion ? 0 : 10))
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture(perform: finished)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .task { await play() }
    }

    private var icon: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(stops: [
                    .init(color: Self.teal.opacity(0.30), location: 0),
                    .init(color: Self.teal.opacity(0.24), location: 0.45),
                    .init(color: Color(red: 0.36, green: 0.96, blue: 0.85).opacity(0.88), location: 0.70),
                    .init(color: Self.teal.opacity(0.34), location: 0.82),
                    .init(color: Self.teal.opacity(0), location: 1)
                ], center: .center, startRadius: 0, endRadius: points(300)))
                .frame(width: points(600), height: points(600))
                .scaleEffect(soul || reduceMotion ? 1 : 0.4)
                .opacity(soul ? 1 : 0)
            Circle()
                .fill(RadialGradient(stops: [
                    .init(color: .white, location: 0),
                    .init(color: .white, location: 0.2),
                    .init(color: Color(red: 0.77, green: 1, blue: 0.94).opacity(0.72), location: 0.36),
                    .init(color: Self.mint.opacity(0.20), location: 0.66),
                    .init(color: Self.mint.opacity(0), location: 1)
                ], center: .center, startRadius: 0, endRadius: points(200)))
                .frame(width: points(400), height: points(400))
                .scaleEffect(spirit || reduceMotion ? 1 : 0.2)
                .opacity(spirit ? 1 : 0)
            Circle()
                .trim(from: 0, to: ring || reduceMotion ? 1 : 0)
                .rotation(.degrees(-90))
                .stroke(LinearGradient(colors: [
                    Color(red: 1, green: 0.88, blue: 0.64), Color(red: 1, green: 0.62, blue: 0.38), Color(red: 0.93, green: 0.37, blue: 0.24)
                ], startPoint: UnitPoint(x: 0.16, y: 0), endPoint: UnitPoint(x: 0.83, y: 1)),
                        style: StrokeStyle(lineWidth: points(100), lineCap: .round))
                .frame(width: points(744), height: points(744))
                .opacity(ring ? 1 : 0)
        }
    }

    private static let teal = Color(red: 0.18, green: 0.85, blue: 0.74)
    private static let mint = Color(red: 0.43, green: 0.97, blue: 0.85)

    private func points(_ units: CGFloat) -> CGFloat { units * Self.side / 1024 }

    private func play() async {
        withAnimation(.easeOut(duration: 0.35)) { spirit = true }
        withAnimation(.easeOut(duration: 0.45).delay(0.2)) { soul = true }
        withAnimation(.easeInOut(duration: 0.7).delay(0.4)) { ring = true }
        withAnimation(.easeOut(duration: 0.35).delay(0.8)) { named = true }
        guard (try? await Task.sleep(for: .seconds(1.6))) != nil else { return }
        finished()
    }
}
