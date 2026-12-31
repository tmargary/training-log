import SwiftUI
import TrainingCore

/// A common way to do an exercise wrong, with a clip of it.
struct ExerciseMistake: Decodable, Identifiable {
    /// The name of the clip, `rdl--knees` for a mistake in `rdl`.
    let clip: String
    let titleEn: String
    let titleHy: String
    /// What goes wrong.
    let effectEn: String
    let effectHy: String
    /// What to do instead.
    let fixEn: String
    let fixHy: String

    var id: String { clip }
    var url: URL? { ExerciseClips.url(for: clip) }
    func title(_ language: TrainingLanguage) -> String { language.text(titleEn, titleHy) }

    /// By the clip of the exercise done right.
    static let all: [String: [ExerciseMistake]] = {
        guard let file = Bundle.main.url(forResource: "ExerciseMistakes", withExtension: "json"), let data = try? Data(contentsOf: file) else { return [:] }
        return (try? JSONDecoder().decode([String: [ExerciseMistake]].self, from: data)) ?? [:]
    }()
}

extension WorkoutStore {
    /// The mistakes that can be shown next to the clip of an exercise. One whose clip is not drawn yet is left out.
    func mistakes(of id: String) -> [ExerciseMistake] {
        guard let clip = clip(for: id) else { return [] }
        return (ExerciseMistake.all[clip.deletingPathExtension().lastPathComponent] ?? []).filter { $0.url != nil }
    }
}

/// A picture of each common mistake. Nothing moves until one is tapped, so the exercise done right stays in the foreground.
struct ExerciseMistakesSection: View {
    let right: URL
    let mistakes: [ExerciseMistake]
    /// The mistakes in words, which can name others.
    let note: String
    let language: TrainingLanguage
    @State private var shown: ExerciseMistake?

    var body: some View {
        Section(language.text("Common mistakes", "Տարածված սխալներ")) {
            AdaptiveRow(alignment: .top) {
                ForEach(mistakes) { mistake in
                    Button { shown = mistake } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            ExerciseThumbnail(name: mistake.url?.lastPathComponent, side: 120)
                                .overlay(alignment: .bottomTrailing) {
                                    Image(systemName: "play.circle.fill").font(.title2).foregroundStyle(.white, .black.opacity(0.55)).padding(8)
                                }
                            Text(mistake.title(language)).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(mistake.title(language))
                    .accessibilityHint(language.text("Shows the mistake next to the right movement", "Ցույց է տալիս սխալը ճիշտ շարժման կողքին"))
                    .accessibilityIdentifier("mistake-\(mistake.clip)")
                }
            }
            .padding(.vertical, 6)
            // On the section, every row of it would open the page, and they close each other's.
            .sheet(item: $shown) { MistakeSheet(right: right, mistake: $0, language: language) }
            if !note.isEmpty { Text(note).font(.subheadline).foregroundStyle(Color.secondaryText) }
        }
    }
}

/// The exercise done right and the mistake next to each other, in step.
private struct MistakeSheet: View {
    let right: URL
    let mistake: ExerciseMistake
    let language: TrainingLanguage
    @State private var playing = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(spacing: 10) {
                        ZStack(alignment: .bottomTrailing) {
                            LoopingClip(urls: [right, mistake.url].compactMap(\.self), isPlaying: playing)
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel(language.text("The right movement next to the mistake", "Ճիշտ շարժումը սխալի կողքին"))
                                .accessibilityAddTraits(.isImage)
                                .accessibilityIdentifier("mistake-clip")
                            PlaybackButton(playing: $playing, playLabel: language.text("Play movement", "Ցուցադրել շարժումը"),
                                           pauseLabel: language.text("Pause movement", "Դադարեցնել շարժումը"))
                        }
                        HStack(spacing: 2) {
                            caption(language.text("Right", "Ճիշտ"), isRight: true)
                            caption(language.text("Mistake", "Սխալ"), isRight: false)
                        }.accessibilityHidden(true)
                    }
                    VStack(alignment: .leading, spacing: 16) {
                        point(language.text("What goes wrong", "Ինչն է սխալ"), language.text(mistake.effectEn, mistake.effectHy), isRight: false)
                        point(language.text("Do this instead", "Ինչպես անել"), language.text(mistake.fixEn, mistake.fixHy), isRight: true)
                    }.padding(.horizontal, 20)
                }.padding(.bottom, 20)
            }
            .background(Color.screen)
            .navigationTitle(mistake.title(language))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) {
                Button(language.text("Close", "Փակել")) { dismiss() }.accessibilityIdentifier("close-mistake")
            } }
        }
        // At half the screen, what to do instead was hidden below the edge.
        .presentationDetents([.fraction(0.75), .large])
        .presentationDragIndicator(.visible)
        .onAppear { playing = !reduceMotion }
    }

    private func icon(_ isRight: Bool) -> some View {
        Image(systemName: isRight ? "checkmark.circle.fill" : "xmark.circle.fill").foregroundStyle(isRight ? Color.success : .red).accessibilityHidden(true)
    }

    private func caption(_ text: String, isRight: Bool) -> some View {
        HStack(spacing: 6) { icon(isRight); Text(text) }.font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity)
    }

    private func point(_ title: String, _ text: String, isRight: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            icon(isRight)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(text)
            }
        }.accessibilityElement(children: .combine)
    }
}
