import SwiftUI

/// The icon comes together as the app starts: spirit, then soul, then the body around them.
/// Body and soul swing around each other and land as the two o's of the name. Then they join again,
/// and the camera flies through them into the app. A tap skips it.
struct OpeningAnimation: View {
    /// The name as it is spoken. The word on screen is the logo, which needs its two o's in every language.
    let name: String
    let finished: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @State private var clock = FrameClock()
    @State private var isShown = false

    var body: some View {
        let palette = colorScheme == .dark ? OpeningPalette.dark : .light
        Group {
            if reduceMotion {
                palette.background.overlay { OpeningScene(moment: .settled, palette: palette).opacity(isShown ? 1 : 0) }
            } else {
                TimelineView(.animation) { context in
                    let time = clock.time(at: context.date)
                    OpeningScene(moment: OpeningMoment.timeline.value(time: time), palette: palette)
                        .onChange(of: time >= OpeningMoment.timeline.duration) { finished() }
                }
            }
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture(perform: finished)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .task {
            guard reduceMotion else { return }
            withAnimation(.easeOut(duration: 0.35)) { isShown = true }
            if (try? await Task.sleep(for: .seconds(1.2))) != nil { finished() }
        }
    }
}

/// One moment of the opening.
struct OpeningMoment {
    var spirit = 0.0
    var soul = 0.0
    /// How much of the body's ring is drawn.
    var body = 0.0
    /// From the icon in the middle, 0, to the o's in the word, 1.
    var travel = 0.0
    /// The way around each other, in turns. Whole turns put the body on the left.
    var turn = -1.0
    /// How far each circle swings out beyond its place, in points.
    var swing = 0.0
    var letters = 0.0
    /// The soul's way from its place in the word back into the body.
    var join = 0.0
    /// The camera's way through the body's ring, until nothing of it is left on the screen.
    var zoom = 0.0

    static let settled = OpeningMoment(spirit: 1, soul: 1, body: 1, travel: 1, turn: 0, letters: 1)

    @MainActor static let timeline = KeyframeTimeline(initialValue: OpeningMoment()) {
        KeyframeTrack(\.spirit) { CubicKeyframe(1, duration: 0.3) }
        KeyframeTrack(\.soul) {
            LinearKeyframe(0, duration: 0.12)
            CubicKeyframe(1, duration: 0.35)
        }
        KeyframeTrack(\.body) {
            LinearKeyframe(0, duration: 0.2)
            CubicKeyframe(1, duration: 0.5)
        }
        KeyframeTrack(\.travel) {
            LinearKeyframe(0, duration: 0.75)
            CubicKeyframe(1, duration: 0.75)
        }
        KeyframeTrack(\.turn) {
            LinearKeyframe(-1, duration: 0.75)
            CubicKeyframe(0, duration: 0.8)
        }
        KeyframeTrack(\.swing) {
            LinearKeyframe(0, duration: 0.75)
            CubicKeyframe(46, duration: 0.4)
            // They bump into each other as they land.
            CubicKeyframe(-3, duration: 0.4)
            SpringKeyframe(0, duration: 0.4, spring: .init(duration: 0.3, bounce: 0.5))
        }
        KeyframeTrack(\.letters) {
            LinearKeyframe(0, duration: 1.2)
            CubicKeyframe(1, duration: 0.35)
        }
        KeyframeTrack(\.join) {
            LinearKeyframe(0, duration: 2.05)
            CubicKeyframe(1, duration: 0.35)
        }
        KeyframeTrack(\.zoom) {
            LinearKeyframe(0, duration: 2.1)
            CubicKeyframe(1, duration: 0.85)
        }
    }
}

/// The colours of the icon, which differ on a light and a dark background.
struct OpeningPalette {
    /// Also the colour of the launch screen (`LaunchBackground`), so that nothing flashes before the opening.
    let background: Color
    let letters: Color
    let edge: Color
    let soft: Gradient
    let light: Gradient

    /// Pomegranate.
    static let body = Gradient(colors: [Color(red: 1, green: 0.604, blue: 0.561), Color(red: 0.851, green: 0.188, blue: 0.298), Color(red: 0.549, green: 0.063, blue: 0.2)])

    static let dark = OpeningPalette(background: Color(red: 0.071, green: 0.106, blue: 0.102), letters: .white,
                                     teal: Color(red: 0.18, green: 0.85, blue: 0.74), inside: 0.27, edge: Color(red: 0.36, green: 0.96, blue: 0.85),
                                     glow: Color(red: 0.43, green: 0.97, blue: 0.85))
    /// The disc is denser, because white light needs something to shine on.
    static let light = OpeningPalette(background: Color(red: 0.98, green: 0.965, blue: 0.94), letters: Color(red: 0.071, green: 0.106, blue: 0.102),
                                      teal: Color(red: 0.16, green: 0.74, blue: 0.65), inside: 0.62, edge: Color(red: 0.05, green: 0.62, blue: 0.54),
                                      glow: .white)

    private init(background: Color, letters: Color, teal: Color, inside: Double, edge: Color, glow: Color) {
        self.background = background
        self.letters = letters
        self.edge = edge
        soft = Gradient(stops: [
            .init(color: teal.opacity(inside + 0.03), location: 0),
            .init(color: teal.opacity(inside - 0.03), location: 0.45),
            .init(color: edge.opacity(0.88), location: 0.70),
            .init(color: teal.opacity(0.34), location: 0.82),
            .init(color: teal.opacity(0), location: 1)
        ])
        light = Gradient(stops: [
            .init(color: .white, location: 0),
            .init(color: .white, location: 0.2),
            .init(color: Color(red: 0.77, green: 1, blue: 0.94).opacity(0.72), location: 0.36),
            .init(color: glow.opacity(0.20), location: 0.66),
            .init(color: glow.opacity(0), location: 1)
        ])
    }
}

/// Draws a moment over the app. A canvas is never larger than the screen, so the ring stays sharp and cheap however close the camera is.
struct OpeningScene: View {
    let moment: OpeningMoment
    let palette: OpeningPalette
    /// The size compared to the opening.
    var scale: CGFloat = 1
    var showsBackground = true

    /// The side of the icon's 1024-unit canvas, in points.
    private static let side: CGFloat = 300
    /// The outer size, the stroke and the distance of the o's, to match the letters beside them.
    private static let letter: CGFloat = 38, stroke: CGFloat = 8, gap: CGFloat = 4
    /// The place of both o's between the letters.
    static let pair = letter * 2 + gap * 3
    static func font(scale: CGFloat = 1) -> Font { .system(size: 68 * scale, weight: .semibold, design: .rounded) }
    /// The icon at the size of a letter.
    private static let small = letter / points(844)

    var body: some View {
        Canvas { context, page in
            // Everything is measured in the points of the opening.
            context.scaleBy(x: scale, y: scale)
            let size = CGSize(width: page.width / scale, height: page.height / scale)
            let middle = CGPoint(x: size.width / 2, y: size.height / 2)
            let before = context.resolve(letters("Am")), after = context.resolve(letters("r"))
            let unlimited = CGSize(width: CGFloat.infinity, height: .infinity)
            let left = before.measure(in: unlimited), right = after.measure(in: unlimited)
            let pair = Self.letter * 2 + Self.gap
            let start = middle.x - (left.width + right.width + pair + Self.gap * 2) / 2
            // Round letters reach a little below the line.
            let line = middle.y + Self.letter / 2 - 1
            let place = CGPoint(x: start + left.width + Self.gap + pair / 2, y: middle.y)

            let centre = CGPoint(x: mix(middle.x, place.x), y: place.y)
            let radius = (Self.letter + Self.gap) / 2 * moment.travel + moment.swing, angle = moment.turn * 2 * .pi
            let way = CGPoint(x: cos(angle) * radius, y: sin(angle) * radius)
            let body = CGPoint(x: centre.x - way.x, y: centre.y - way.y)
            let apart = 1 - 2 * moment.join
            let soul = CGPoint(x: centre.x + way.x * apart, y: centre.y + way.y * apart)

            // The camera ends when the inside of the ring is larger than the screen. Equal steps look like an even speed.
            let last = hypot(size.width, size.height) / (Self.letter - Self.stroke * 2) * 1.05
            let camera = pow(last, moment.zoom)
            let centred = (1 - 1 / camera) / (1 - 1 / last)

            if showsBackground { context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(palette.background)) }
            context.translateBy(x: body.x + (middle.x - body.x) * centred, y: body.y + (middle.y - body.y) * centred)
            context.scaleBy(x: camera, y: camera)
            context.translateBy(x: -body.x, y: -body.y)

            // Letters come out from behind the circles.
            var word = context
            word.opacity = moment.letters
            let hidden = 14 * (1 - moment.letters)
            word.draw(before, at: CGPoint(x: start + hidden, y: line), anchor: baseline(before, left))
            word.draw(after, at: CGPoint(x: place.x + pair / 2 + Self.gap - hidden, y: line), anchor: baseline(after, right))

            openRing(in: context, at: body)
            drawSoul(in: context, at: soul)
            drawBody(in: context, at: body)
        }
    }

    private func letters(_ text: String) -> Text { Text(verbatim: text).font(Self.font()).foregroundStyle(palette.letters) }

    private func baseline(_ text: GraphicsContext.ResolvedText, _ size: CGSize) -> UnitPoint {
        UnitPoint(x: 0, y: text.firstBaseline(in: size) / size.height)
    }

    // MARK: Circles

    private var bodyStroke: CGFloat { mix(Self.points(100), Self.stroke) }
    private var bodySize: CGFloat { mix(Self.points(844), Self.letter) - bodyStroke }
    /// How far the camera has passed through the light. Behind it is the app.
    private var passed: Double { min(max((moment.zoom - 0.4) / 0.35, 0), 1) }

    private func openRing(in context: GraphicsContext, at centre: CGPoint) {
        guard passed > 0 else { return }
        var window = context
        window.blendMode = .destinationOut
        window.fill(circle(centre, bodySize), with: .color(.black.opacity(passed)))
    }

    private func drawBody(in context: GraphicsContext, at centre: CGPoint) {
        guard moment.body > 0 else { return }
        let size = bodySize + bodyStroke, corner = CGPoint(x: centre.x - size / 2, y: centre.y - size / 2)
        let arc = Path { $0.addArc(center: centre, radius: bodySize / 2, startAngle: .degrees(-90), endAngle: .degrees(-90 + 360 * moment.body), clockwise: false) }
        context.stroke(arc, with: .linearGradient(OpeningPalette.body, startPoint: CGPoint(x: corner.x + size * 0.16, y: corner.y), endPoint: CGPoint(x: corner.x + size * 0.83, y: corner.y + size)),
                       style: StrokeStyle(lineWidth: bodyStroke, lineCap: .round))
    }

    /// The soft circle with the light inside. As a letter it is a clear ring that keeps a little of its glow.
    private func drawSoul(in context: GraphicsContext, at centre: CGPoint) {
        var context = context
        context.opacity = 1 - passed
        let isLetter = moment.travel * (1 - moment.join)
        let glow = soulSize(600, letter: Self.letter * 1.7) * (0.4 + 0.6 * moment.soul)
        var soft = context
        soft.opacity *= moment.soul * (1 - isLetter * 0.6)
        soft.fill(circle(centre, glow), with: .radialGradient(palette.soft, center: centre, startRadius: 0, endRadius: glow / 2))
        var clear = context
        clear.opacity *= max(0, isLetter * 2 - 1)
        clear.stroke(circle(centre, soulSize(470, letter: Self.letter) - Self.stroke), with: .color(palette.edge), lineWidth: Self.stroke)
        let light = soulSize(400, letter: Self.letter * 0.7) * (0.2 + 0.8 * moment.spirit)
        context.opacity *= moment.spirit
        context.fill(circle(centre, light), with: .radialGradient(palette.light, center: centre, startRadius: 0, endRadius: light / 2))
    }

    /// A size in the icon that becomes one in the word, and then the icon's again within the small ring.
    private func soulSize(_ units: CGFloat, letter: CGFloat) -> CGFloat {
        let size = mix(Self.points(units), letter)
        return size + (Self.points(units) * Self.small - size) * moment.join
    }

    private static func points(_ units: CGFloat) -> CGFloat { units * side / 1024 }
    private func mix(_ icon: CGFloat, _ word: CGFloat) -> CGFloat { icon + (word - icon) * moment.travel }
    private func circle(_ centre: CGPoint, _ size: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: centre.x - size / 2, y: centre.y - size / 2, width: size, height: size))
    }
}

/// The name as the opening leaves it, with the two circles as its o's.
struct Wordmark: View {
    /// The name as it is spoken.
    let name: String
    /// The size compared to the opening.
    let scale: CGFloat
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        // The hidden letters give the word its size. The glow of the soft circle reaches beyond it.
        HStack(spacing: 0) {
            Text(verbatim: "Am")
            Color.clear.frame(width: OpeningScene.pair * scale, height: 1)
            Text(verbatim: "r")
        }
        .font(OpeningScene.font(scale: scale)).lineLimit(1).fixedSize().hidden()
        .overlay {
            OpeningScene(moment: .settled, palette: colorScheme == .dark ? .dark : .light, scale: scale, showsBackground: false)
                .padding(-12)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .accessibilityAddTraits(.isHeader)
    }
}
