import SwiftUI
import TrainingCore

/// Fills the page when a workout is finished: every exercise draws its part of a ring, the parts close to a circle
/// around a check mark and the total counts up. Then it makes way for the summary by itself. A tap continues at once.
struct FinishMoment: View {
    struct Content {
        /// The finished sets of each exercise, which decide the length of its part.
        let sets: [Int]
        let volume: Double
        let minutes: Int

        init(_ workout: WorkoutSession) {
            sets = workout.trainedExercises.map { $0.sets.count(where: \.isLogged) }
            volume = WorkoutLogging().volume(workout)
            minutes = workout.durationMinutes ?? 0
        }
    }

    /// Left out with Reduce Motion, for VoiceOver, which reads the summary at once, and in UI tests that do not ask for it.
    static var usualSeconds: Double? {
        if UITestSupport.isActive { return UITestSupport.finishSeconds }
        return UIAccessibility.isReduceMotionEnabled || UIAccessibility.isVoiceOverRunning ? nil : 1.2
    }

    let content: Content
    /// How long the finished picture stays.
    let seconds: Double
    let language: TrainingLanguage
    let close: () -> Void
    @State private var clock = FrameClock()
    @State private var opened = Date()
    @State private var isLeaving = false
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { page in
            let side = min(page.size.width * 0.8, page.size.height * 0.45)
            TimelineView(.animation(paused: isLeaving)) { context in
                let time = clock.time(at: context.date), progress = FinishProgress.timeline.value(time: time)
                VStack(spacing: 20) {
                    FinishRing(sets: content.sets, progress: progress, palette: colorScheme == .dark ? .dark : .light)
                        .frame(width: side, height: side)
                        .scaleEffect(isLeaving ? 0.2 : 1)
                        .offset(y: isLeaving ? -page.size.height / 2 : 0)
                    totals(progress.total)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // Each finished part can be felt, and the circle closes with the sound of a finished workout.
                .sensoryFeedback(.impact(weight: .light), trigger: progress.finishedParts(of: content.sets))
                .sensoryFeedback(.success, trigger: progress.check > 0)
                .onChange(of: progress.check > 0) { SoundEffect.workoutDone.play() }
                .onChange(of: time >= FinishProgress.timeline.duration + seconds) { leave() }
            }
        }
        .background { HeroBackground().background(Color.screen).ignoresSafeArea() }
        .opacity(isLeaving ? 0 : 1)
        .contentShape(Rectangle())
        // The second tap of a double tap on the finish button lands here and must not skip the ring.
        .onTapGesture { if Date().timeIntervalSince(opened) > 0.5 { leave() } }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("finish-moment")
        .onAppear { opened = Date() }
    }

    private func totals(_ progress: Double) -> some View {
        let count = content.sets.reduce(0, +)
        return VStack(spacing: 8) {
            Text(language.text("Workout complete", "Մարզումն ավարտված է")).font(.title3.weight(.semibold)).foregroundStyle(Color.brand)
            // Exercises without a weight have no volume, so the sets are counted instead.
            Text(content.volume > 0 ? language.kilograms(content.volume * progress, digits: 0) : language.sets(Int((Double(count) * progress).rounded())))
                .font(.system(size: 52, weight: .bold, design: .rounded)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
            Text([content.volume > 0 ? language.sets(count) : nil, language.minutes(content.minutes)].compactMap { $0 }.joined(separator: " · "))
                .font(.title3).foregroundStyle(Color.secondaryText)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24)
        .opacity(min(1, progress * 4))
        .offset(y: 16 * (1 - min(1, progress * 2)))
    }

    private func leave() {
        guard !isLeaving else { return }
        withAnimation(.easeOut(duration: 0.3)) { isLeaving = true } completion: { close() }
    }
}

/// One moment of the finished workout.
struct FinishProgress {
    /// How much of the ring is drawn.
    var drawn = 0.0
    /// How far the gaps between the exercises have closed.
    var closed = 0.0
    var disc = 0.0
    var check = 0.0
    /// A ring that spreads and is gone at one.
    var spread = 0.0
    var total = 0.0

    @MainActor static let timeline = KeyframeTimeline(initialValue: FinishProgress()) {
        KeyframeTrack(\.drawn) {
            LinearKeyframe(0, duration: 0.15)
            CubicKeyframe(1, duration: 0.9)
        }
        KeyframeTrack(\.closed) {
            LinearKeyframe(0, duration: 1.0)
            CubicKeyframe(1, duration: 0.25)
        }
        KeyframeTrack(\.disc) {
            LinearKeyframe(0, duration: 1.05)
            SpringKeyframe(1, duration: 0.5, spring: Spring(duration: 0.4, bounce: 0.4))
        }
        KeyframeTrack(\.check) {
            LinearKeyframe(0, duration: 1.2)
            CubicKeyframe(1, duration: 0.3)
        }
        KeyframeTrack(\.spread) {
            LinearKeyframe(0, duration: 1.2)
            CubicKeyframe(1, duration: 0.6)
        }
        KeyframeTrack(\.total) {
            LinearKeyframe(0, duration: 1.15)
            CubicKeyframe(1, duration: 0.7)
        }
    }

    /// Where each part of the ring begins and ends, in turns.
    static func parts(of sets: [Int]) -> [ClosedRange<Double>] {
        let total = Double(max(1, sets.reduce(0, +)))
        var end = 0.0
        return sets.map { count in
            let start = end
            end += Double(count) / total
            return start...max(start, end)
        }
    }

    func finishedParts(of sets: [Int]) -> Int { Self.parts(of: sets).count { $0.upperBound <= drawn + 0.001 } }
}

/// The ring, disc and check mark in the colours of the icon.
struct FinishRing: View {
    let sets: [Int]
    let progress: FinishProgress
    let palette: OpeningPalette

    var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height), middle = CGPoint(x: size.width / 2, y: size.height / 2)
            // Leaves room for the ring that spreads.
            let line = side * 0.085, radius = side * 0.36
            if progress.spread > 0, progress.spread < 1 {
                var ring = context
                ring.opacity = 1 - progress.spread
                ring.stroke(circle(middle, radius + line / 2 + side * 0.1 * progress.spread), with: .color(palette.edge), lineWidth: 2)
            }
            if progress.disc > 0 {
                let glow = side * 0.3 * progress.disc
                context.fill(circle(middle, glow), with: .radialGradient(palette.soft, center: middle, startRadius: 0, endRadius: glow))
                context.fill(circle(middle, side * 0.2 * progress.disc), with: .color(.prominentFill))
            }
            let shading = GraphicsContext.Shading.linearGradient(OpeningPalette.body, startPoint: CGPoint(x: middle.x - radius * 0.7, y: middle.y - radius),
                                                                 endPoint: CGPoint(x: middle.x + radius * 0.7, y: middle.y + radius))
            // Round ends reach beyond the part by half the line.
            let gap = (line * 1.5) / (2 * .pi * radius) * (1 - progress.closed)
            for part in FinishProgress.parts(of: sets) where !part.isEmpty {
                let start = part.lowerBound + gap / 2, end = min(part.upperBound - gap / 2, progress.drawn)
                guard end > start else { continue }
                let arc = Path { $0.addArc(center: middle, radius: radius, startAngle: .degrees(start * 360 - 90), endAngle: .degrees(end * 360 - 90), clockwise: false) }
                context.stroke(arc, with: shading, style: StrokeStyle(lineWidth: line, lineCap: .round))
            }
            if progress.check > 0 {
                let mark = Path { path in
                    path.move(to: CGPoint(x: middle.x - side * 0.085, y: middle.y + side * 0.005))
                    path.addLine(to: CGPoint(x: middle.x - side * 0.025, y: middle.y + side * 0.065))
                    path.addLine(to: CGPoint(x: middle.x + side * 0.09, y: middle.y - side * 0.06))
                }
                context.stroke(mark.trimmedPath(from: 0, to: progress.check), with: .color(.white), style: StrokeStyle(lineWidth: side * 0.032, lineCap: .round, lineJoin: .round))
            }
        }
        .accessibilityHidden(true)
    }

    private func circle(_ middle: CGPoint, _ radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: middle.x - radius, y: middle.y - radius, width: radius * 2, height: radius * 2))
    }
}
