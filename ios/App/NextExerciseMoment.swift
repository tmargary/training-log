import SwiftUI
import TrainingCore

/// Fills the page when one exercise is done and shows the next one, then makes way by itself. A tap continues at once.
///
/// It appears once per exercise, never between sets, so logging stays immediate.
struct NextExerciseMoment: View {
    struct Content: Identifiable {
        let id = UUID()
        let finished: String
        /// The new estimated maximum, when the finished exercise has a record.
        let record: Double?
        let name: String
        let target: String
        let clip: URL?
        /// Shown when there is no clip.
        let frames: [String]
    }

    let content: Content
    let seconds: Double
    let language: TrainingLanguage
    let close: () -> Void
    private enum Phase { case waiting, shown, leaving }
    @State private var phase = Phase.waiting
    @State private var opened = Date()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { page in
            let side = min(page.size.width * 0.8, page.size.height * 0.5)
            VStack(spacing: 24) {
                VStack(spacing: 6) {
                    Label(content.finished, systemImage: "checkmark.circle.fill").font(.headline).foregroundStyle(Color.success).lineLimit(2)
                    if let record = content.record {
                        Label(language.text("New record · ", "Նոր ռեկորդ · ") + language.kilograms(record, digits: 1), systemImage: "trophy.fill")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(Color.caution).lands { true }
                    }
                }
                .opacity(phase == .shown ? 1 : 0)
                Group {
                    if let clip = content.clip { LoopingClip(url: clip, isPlaying: !reduceMotion) } else { MovingPicture(names: content.frames) }
                }
                .frame(width: side, height: side)
                .clipShape(RoundedRectangle(cornerRadius: side / 8, style: .continuous))
                .shadow(color: .black.opacity(0.25), radius: 24, y: 12)
                // It comes from the side of the later exercises and leaves towards the strip of pictures at the top.
                .scaleEffect(reduceMotion || phase != .leaving ? 1 : 0.2)
                .offset(x: reduceMotion || phase != .waiting ? 0 : page.size.width,
                        y: reduceMotion || phase != .leaving ? 0 : -page.size.height / 2)
                VStack(spacing: 8) {
                    Text(language.text("Next", "Հաջորդը")).font(.title3.weight(.semibold)).foregroundStyle(Color.brand)
                    Text(content.name).font(.system(.largeTitle, design: .rounded).bold()).lineLimit(3).minimumScaleFactor(0.5)
                    Text(content.target).font(.title3).monospacedDigit().foregroundStyle(Color.secondaryText)
                }
                .offset(x: reduceMotion || phase != .waiting ? 0 : page.size.width / 3)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background { HeroBackground().background(Color.screen).ignoresSafeArea() }
        .opacity(phase == .shown ? 1 : 0)
        .contentShape(Rectangle())
        // The second tap of a double tap on the log button lands here and must not skip the picture.
        .onTapGesture { if Date().timeIntervalSince(opened) > 0.5 { leave() } }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("next-exercise")
        .task {
            opened = Date()
            withAnimation(reduceMotion ? Motion.enter : .spring(duration: 0.55, bounce: 0.2)) { phase = .shown }
            do { try await Task.sleep(for: .seconds(seconds)) } catch { return }
            leave()
        }
    }

    private func leave() {
        guard phase == .shown else { return }
        withAnimation(reduceMotion ? Motion.enter : .easeOut(duration: 0.3)) { phase = .leaving } completion: { close() }
    }
}

/// Both positions of an exercise in turn, filling the space it is given.
private struct MovingPicture: View {
    let names: [String]
    @State private var frames: [UIImage] = []
    @State private var index = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color.imageBackground
            if frames.isEmpty { Image(systemName: "dumbbell").font(.system(size: 72)).foregroundStyle(Color.secondaryText) }
            ForEach(frames.indices, id: \.self) { frame in
                Image(uiImage: frames[frame]).resizable().scaledToFit().opacity(frame == index ? 1 : 0)
            }
        }
        .motion(.easeInOut(duration: 0.3), value: index)
        .task {
            for name in names { if let image = await ExerciseImages.image(named: name) { frames.append(image) } }
            while frames.count > 1, !reduceMotion {
                do { try await Task.sleep(for: .seconds(0.8)) } catch { return }
                index = (index + 1) % frames.count
            }
        }
    }
}
