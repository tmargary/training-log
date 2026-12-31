import PhotosUI
import SwiftUI
import TrainingCore

/// The pictures of one of the user's exercises, shown one after another as its animation. They are picked from the
/// photo library, in order, and stored small inside the exercise, so that backups carry them.
struct ExercisePicturesEditor: View {
    @Binding var pictures: [String]
    /// The app's exercise whose pictures are shown while there are no own ones.
    @Binding var source: String?
    let store: WorkoutStore
    let language: TrainingLanguage
    @State private var picked: [PhotosPickerItem] = []
    @State private var failed = false

    private var room: Int { ExerciseLibraryService.pictureLimit - pictures.count }

    var body: some View {
        Section {
            let borrowed = pictures.isEmpty ? source.flatMap(store.exercise) : nil
            let shown = borrowed.flatMap { store.profiles[$0.id]?.frames } ?? pictures
            if shown.count > 1 {
                // A new list of pictures starts the animation again.
                let title = language.text("Animation", "Անիմացիա")
                let play = language.text("Play movement", "Ցուցադրել շարժումը"), pause = language.text("Pause movement", "Դադարեցնել շարժումը")
                Group {
                    if let clip = borrowed.flatMap({ ExerciseClips.url(for: $0.id) }) { ExerciseClipPlayer(title: title, url: clip, playLabel: play, pauseLabel: pause).id(clip) }
                    else { ExerciseTechniqueImage(title: title, names: shown, playLabel: play, pauseLabel: pause).id(shown) }
                }
                .frame(maxHeight: 260)
            }
            if let borrowed {
                BorrowedPicturesNote(exercise: borrowed, language: language)
                Button(language.text("Remove these pictures", "Հեռացնել այս նկարները"), systemImage: "trash", role: .destructive) { source = nil }
                    .accessibilityIdentifier("remove-borrowed-pictures")
            }
            if !pictures.isEmpty {
                ScrollView(.horizontal) {
                    HStack(spacing: 10) {
                        ForEach(Array(pictures.enumerated()), id: \.offset) { index, picture in thumbnail(picture, at: index) }
                    }.padding(.vertical, 4)
                }.scrollIndicators(.hidden)
            }
            if room > 0 {
                PhotosPicker(selection: $picked, maxSelectionCount: room, selectionBehavior: .ordered, matching: .images) {
                    Label(pictures.isEmpty ? language.text("Add pictures", "Ավելացնել նկարներ") : language.text("Add more pictures", "Ավելացնել ևս նկարներ"),
                          systemImage: "photo.badge.plus")
                }
                .accessibilityIdentifier("add-pictures")
            }
            if failed {
                Text(language.text("A picture could not be read.", "Նկարներից մեկը չհաջողվեց կարդալ։")).font(.subheadline).foregroundStyle(Color.caution)
            }
        } header: { Text(language.text("Pictures", "Նկարներ")) } footer: {
            Text(language.text("Add them in the order of the movement, for example start and end. Tap a picture to move or remove it.",
                               "Ավելացրու շարժման հերթականությամբ, օրինակ՝ սկիզբը և ավարտը։ Հպիր նկարին՝ տեղափոխելու կամ հեռացնելու համար։"))
        }
        .onChange(of: picked) { add() }
    }

    private func thumbnail(_ picture: String, at index: Int) -> some View {
        Menu {
            if index > 0 { Button(language.text("Move earlier", "Տեղափոխել առաջ"), systemImage: "arrow.left") { pictures.swapAt(index, index - 1) } }
            if index + 1 < pictures.count { Button(language.text("Move later", "Տեղափոխել հետ"), systemImage: "arrow.right") { pictures.swapAt(index, index + 1) } }
            Button(language.text("Remove", "Հեռացնել"), systemImage: "trash", role: .destructive) { pictures.remove(at: index) }
        } label: {
            ExerciseThumbnail(name: picture, side: 72)
                .overlay(alignment: .bottomTrailing) {
                    Text("\(index + 1)").font(.caption2.bold()).foregroundStyle(.white).padding(5).background(Color.prominentFill, in: Circle()).padding(3)
                }
        }
        .accessibilityLabel(language.text("Picture \(index + 1)", "Նկար \(index + 1)"))
    }

    /// Every row of the section calls this, so the first call takes the choice and leaves nothing for the others.
    private func add() {
        guard !picked.isEmpty else { return }
        let items = picked
        picked = []
        failed = false
        Task {
            for item in items {
                guard room > 0 else { break }
                if let data = try? await item.loadTransferable(type: Data.self), let picture = Self.stored(data) { pictures.append(picture) }
                else { failed = true }
            }
        }
    }

    /// A small upright JPEG, written as text.
    static func stored(_ data: Data) -> String? {
        guard let image = UIImage(data: data) else { return nil }
        let scale = min(1, 480 / max(1, max(image.size.width, image.size.height)))
        let size = CGSize(width: (image.size.width * scale).rounded(), height: (image.size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let small = UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.6) { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return ExerciseLibraryService.picturePrefix + small.base64EncodedString()
    }
}

/// Tells that pictures belong to a similar exercise.
struct BorrowedPicturesNote: View {
    let exercise: ExerciseDefinition
    let language: TrainingLanguage

    var body: some View {
        Text(language.text("Pictures of a similar exercise: ", "Նման վարժության նկարներ՝ ") + exercise.name(language))
            .font(.footnote).foregroundStyle(Color.secondaryText).accessibilityIdentifier("borrowed-pictures")
    }
}
