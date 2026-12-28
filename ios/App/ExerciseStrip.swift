import SwiftUI
import TrainingCore

/// Reports a touch that is held and then moved. Scrolling and taps keep working, because a quicker movement or release fails it.
private struct HoldAndDrag: UIGestureRecognizerRepresentable {
    enum Phase { case began, moved, ended, cancelled }

    /// The pictures are buttons, which would otherwise keep the touch. Scrolling stays exclusive.
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            !(other is UIPanGestureRecognizer)
        }
    }

    let space: NamedCoordinateSpace
    let action: (Phase, CGPoint) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let recognizer = UILongPressGestureRecognizer()
        recognizer.minimumPressDuration = 0.35
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
        let point = context.converter.location(in: space)
        switch recognizer.state {
        case .began: action(.began, point)
        case .changed: action(.moved, point)
        case .ended: action(.ended, point)
        default: action(.cancelled, point)
        }
    }
}

/// Gives way under the finger and springs back. The plain style would fade a held picture.
private struct PictureButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.9 : 1).motion(Motion.slide, value: configuration.isPressed)
    }
}

/// The workout's exercises as pictures with their progress. Tapping one opens its sets, tapping the open one shows
/// its own page. Holding one only picks it up: it follows the finger, the others make room, and a trash can appears
/// below the strip to drop it into.
struct ExerciseStrip: View {
    let exercises: [WorkoutExercise]
    /// The small picture of an exercise.
    let picture: (String) -> String?
    let selected: UUID?
    let language: TrainingLanguage
    let select: (UUID) -> Void
    let add: () -> Void
    let arrange: () -> Void
    /// Moves the first exercise to the place of the second.
    let move: (UUID, UUID) -> Void
    let remove: (UUID) -> Void
    /// Where the exercise's own page grows from.
    let zoom: Namespace.ID
    /// What VoiceOver offers for a picture.
    let options: (WorkoutExercise) -> [PopoverOption]

    private struct Lift: Equatable {
        let id: UUID
        /// Where the picture was grabbed, within the content.
        let start: CGFloat
        /// The finger within the visible part.
        var finger: CGPoint { didSet { hasMoved = hasMoved || distance > 16 } }
        /// Where the finger began, within the visible part.
        let origin: CGPoint
        /// A thumb rolls a little while it holds, so only a clear movement drags the picture.
        private(set) var hasMoved = false
        var distance: CGFloat { hypot(finger.x - origin.x, finger.y - origin.y) }

        init(id: UUID, start: CGFloat, finger: CGPoint) {
            self.id = id; self.start = start; self.finger = finger; origin = finger
        }
    }

    private struct Viewport: Equatable {
        var offset: CGFloat = 0
        var width: CGFloat = 0
        var end: CGFloat = 0
    }

    private final class Latest { var viewport = Viewport() }

    @State private var lift: Lift?
    @State private var height: CGFloat = 0
    /// Set from the hold until shortly after it, because its release also reaches the button.
    @State private var isHolding = false
    /// While a finger slides the strip.
    @State private var isSliding = false
    @State private var frames: [UUID: CGRect] = [:]
    /// Followed only while a picture is lifted.
    @State private var viewport = Viewport()
    /// Changes on every frame while the strip slides, so it is not observed. Drawing all pictures each time would make it stutter.
    @State private var latest = Latest()
    /// Counts taps that open an exercise, because the workout also moves on by itself.
    @State private var taps = 0
    @Namespace private var ring
    @State private var position = ScrollPosition()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let destination = destination
        ScrollViewReader { scroll in
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: Self.spacing) {
                    ForEach(exercises) { picture($0, destination: destination) }
                    tile("plus", language.text("Add exercise", "Ավելացնել վարժություն"), action: add).accessibilityIdentifier("add-exercise")
                    if exercises.count > 1 {
                        tile("arrow.up.arrow.down", language.text("Reorder exercises", "Դասավորել վարժությունները"), action: arrange).accessibilityIdentifier("arrange-strip")
                    }
                }
                .padding(.horizontal, 20).padding(.vertical, 6)
                .coordinateSpace(.named(Self.content))
                .gesture(HoldAndDrag(space: .named(Self.visible), action: drag))
            }
            .coordinateSpace(.named(Self.visible))
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
            .overlay(alignment: .bottom) { ZStack { trash }.motion(Motion.enter, value: lift?.id) }
            .scrollPosition($position)
            .scrollIndicators(.hidden)
            // A lifted picture grows beyond the strip.
            .scrollClipDisabled(lift != nil)
            .onScrollGeometryChange(for: Viewport.self) {
                Viewport(offset: $0.contentOffset.x, width: $0.containerSize.width, end: max(0, $0.contentSize.width - $0.containerSize.width))
            } action: { _, new in
                latest.viewport = new
                if lift != nil { viewport = new }
            }
            // Ends as the finger leaves, while the strip may still roll on.
            .onScrollPhaseChange { _, phase in isSliding = phase == .interacting && !reduceMotion }
            .motion(Motion.value, value: exercises.map(\.id))
            .sensoryFeedback(.selection, trigger: destination) { old, new in old != nil && new != nil }
            .sensoryFeedback(.impact, trigger: lift?.id)
            .sensoryFeedback(.warning, trigger: isOverTrash) { _, over in over }
            .sensoryFeedback(.selection, trigger: taps)
            .motion(Motion.slide, value: selected)
            .task(id: lift?.id) { await scrollAtEdges() }
            .onChange(of: selected, initial: true) { _, id in withAnimation(reduceMotion ? nil : Motion.slide) { scroll.scrollTo(id, anchor: .center) } }
        }
    }

    // MARK: Moving a picture

    private nonisolated static let content = "exercise-strip-content"
    private nonisolated static let visible = "exercise-strip"
    private static let spacing: CGFloat = 12

    /// Below the strip the picture is on its way to the trash can, and no longer changes places.
    private var isBelow: Bool { lift.map { $0.hasMoved && $0.finger.y > height } ?? false }
    private var isOverTrash: Bool { isBelow && lift.map { abs($0.finger.x - viewport.width / 2) < 72 } == true }

    /// How far down the lifted picture is from its place.
    private var liftDrop: CGFloat {
        guard let lift, lift.hasMoved else { return 0 }
        return max(0, lift.finger.y - lift.origin.y)
    }

    /// How far the lifted picture is from its place. Within the strip it stays between the first and the last exercise.
    private var liftOffset: CGFloat {
        guard let lift, let frame = frames[lift.id], let first = exercises.first.flatMap({ frames[$0.id] }), let last = exercises.last.flatMap({ frames[$0.id] }) else { return 0 }
        let pulled = lift.finger.x + viewport.offset - lift.start
        return isBelow ? pulled : min(max(pulled, first.minX - frame.minX), last.maxX - frame.maxX)
    }

    /// The place the lifted picture would take: past every neighbour whose middle its edge has crossed.
    private var destination: Int? {
        guard !isBelow, let lift, let origin = exercises.firstIndex(where: { $0.id == lift.id }), let frame = frames[lift.id]?.offsetBy(dx: liftOffset, dy: 0) else { return nil }
        let after = exercises[(origin + 1)...].count { frames[$0.id].map { frame.maxX > $0.midX } ?? false }
        let before = exercises[..<origin].count { frames[$0.id].map { frame.minX < $0.midX } ?? false }
        return origin + after - before
    }

    /// Neighbours between the old and the new place move over by the width of the lifted picture.
    private func offset(of exercise: WorkoutExercise, destination: Int?) -> CGFloat {
        if exercise.id == lift?.id { return liftOffset }
        guard let lift, let destination, let origin = exercises.firstIndex(where: { $0.id == lift.id }),
              let index = exercises.firstIndex(where: { $0.id == exercise.id }) else { return 0 }
        let step = (frames[lift.id]?.width ?? 0) + Self.spacing
        if (origin...max(origin, destination)).contains(index) { return -step }
        if (min(origin, destination)...origin).contains(index) { return step }
        return 0
    }

    private func drag(_ phase: HoldAndDrag.Phase, _ point: CGPoint) {
        switch phase {
        case .began:
            viewport = latest.viewport
            let grabbed = point.x + viewport.offset
            guard let exercise = exercises.first(where: { frames[$0.id].map { ($0.minX...$0.maxX).contains(grabbed) } ?? false }) else { return }
            isHolding = true
            lift = Lift(id: exercise.id, start: grabbed, finger: point)
        case .moved: lift?.finger = point
        case .ended, .cancelled:
            Task { try? await Task.sleep(for: .milliseconds(250)); isHolding = lift != nil }
            guard let lift else { return }
            let isRemoved = phase == .ended && isOverTrash
            let target = phase == .ended && lift.hasMoved ? destination.map { exercises[$0].id } : nil
            // The new order and the offsets change together, so nothing jumps.
            withAnimation(reduceMotion ? nil : Motion.value) {
                self.lift = nil
                if isRemoved { remove(lift.id) }
                else if let target, target != lift.id { move(lift.id, target) }
            }
        }
    }

    /// Scrolls while the lifted picture is held near an edge, faster the closer it is.
    private func scrollAtEdges() async {
        let margin: CGFloat = 48
        while let lift, (try? await Task.sleep(for: .milliseconds(16))) != nil {
            guard lift.hasMoved, !isBelow else { continue }
            let pull = max(0, lift.finger.x - (viewport.width - margin)) - max(0, margin - lift.finger.x)
            let offset = min(max(0, viewport.offset + min(max(pull / 5, -9), 9)), viewport.end)
            if offset != viewport.offset { position.scrollTo(x: offset) }
        }
    }

    /// Shown while a picture is held. It grows and fills when the picture is over it.
    @ViewBuilder private var trash: some View {
        if lift != nil {
            Image(systemName: "trash.fill").font(.title2)
                .foregroundStyle(isOverTrash ? Color.white : .red)
                .frame(width: 64, height: 64)
                .background(isOverTrash ? AnyShapeStyle(.red) : AnyShapeStyle(.regularMaterial), in: Circle())
                .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
                .scaleEffect(isOverTrash && !reduceMotion ? 1.25 : 1)
                .motion(Motion.slide, value: isOverTrash)
                // Its top is just under the strip.
                .offset(y: 72)
                .transition(.scale.combined(with: .opacity))
                .accessibilityHidden(true)
        }
    }

    // MARK: Pictures

    private func picture(_ exercise: WorkoutExercise, destination: Int?) -> some View {
        let isLifted = lift?.id == exercise.id, options = self.options(exercise)
        return Button { if !isHolding { taps += 1; select(exercise.id) } } label: { item(exercise) }
            .buttonStyle(PictureButtonStyle())
            .scaleEffect(isLifted ? 1.15 : max(slidingScale, exercise.id == selected ? 1.06 : 1))
            .motion(Motion.slide, value: isSliding)
            .shadow(color: .black.opacity(isLifted ? 0.25 : 0), radius: 8, y: 4)
            .motion(Motion.enter, value: isLifted)
            .offset(x: offset(of: exercise, destination: destination), y: isLifted ? liftDrop : 0)
            // The lifted picture follows the finger without delay.
            .motion(Motion.value, value: isLifted ? nil : destination)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.content)) } action: { frames[exercise.id] = $0 }
            .zIndex(isLifted ? 1 : 0)
            .id(exercise.id)
            .accessibilityLabel(exercise.definition.name(language))
            .accessibilityValue("\(logged(exercise))/\(exercise.sets.count) " + language.text("sets", "մոտեցում"))
            .accessibilityAddTraits(exercise.id == selected ? .isSelected : [])
            .accessibilityHint(exercise.id == selected ? language.text("Shows technique and history", "Ցուցադրում է տեխնիկան և պատմությունը") : "")
            .accessibilityActions {
                ForEach(options) { option in if option.isEnabled { Button(option.title, action: option.action) } }
                if let index = exercises.firstIndex(where: { $0.id == exercise.id }) {
                    if index > 0 { Button(language.text("Move earlier", "Տեղափոխել առաջ")) { move(exercise.id, exercises[index - 1].id) } }
                    if index + 1 < exercises.count { Button(language.text("Move later", "Տեղափոխել հետ")) { move(exercise.id, exercises[index + 1].id) } }
                }
            }
            .accessibilityIdentifier("workout-exercise")
    }

    private static let side: CGFloat = 48
    /// Fits the space around the pictures, so nothing is cut off or overlaps.
    private var slidingScale: CGFloat { isSliding ? 1.12 : 1 }

    private func tile(_ symbol: String, _ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.title3.weight(.semibold)).foregroundStyle(Color.brand)
                .frame(width: Self.side, height: Self.side)
                .background(Color.imageBackground, in: RoundedRectangle(cornerRadius: Self.side / 4, style: .continuous))
        }
        .buttonStyle(.plain).scaleEffect(slidingScale).motion(Motion.slide, value: isSliding).accessibilityLabel(title)
    }

    private func logged(_ exercise: WorkoutExercise) -> Int { exercise.sets.filter(\.isLogged).count }

    private func item(_ exercise: WorkoutExercise) -> some View {
        let isSelected = exercise.id == selected
        return VStack(spacing: 4) {
            ExerciseThumbnail(name: picture(exercise.definition.id), side: Self.side)
                .zoomSource(exercise.id, in: zoom)
                .overlay {
                    // One ring, which moves from picture to picture.
                    if isSelected {
                        RoundedRectangle(cornerRadius: Self.side / 4, style: .continuous).strokeBorder(Color.brand, lineWidth: 3)
                            .matchedGeometryEffect(id: "ring", in: ring)
                    }
                }
            if exercise.isComplete {
                Image(systemName: "checkmark.circle.fill").font(.footnote).imageScale(.large).foregroundStyle(Color.success)
                    // The symbol would mark the picture as selected.
                    .accessibilityHidden(true)
            } else {
                Text("\(logged(exercise))/\(exercise.sets.count)").rollingNumber(Double(logged(exercise))).foregroundStyle(isSelected ? Color.brand : .secondaryText)
            }
        }
        .font(.caption.weight(isSelected ? .bold : .regular))
        .contentShape(Rectangle())
    }
}

extension WorkoutExercise {
    var isComplete: Bool { !sets.isEmpty && sets.allSatisfy(\.isLogged) }
}
