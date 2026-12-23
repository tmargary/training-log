import SwiftUI
import TrainingCore

@MainActor
struct ExerciseLibraryView: View {
    @ObservedObject var store: WorkoutStore
    let language: TrainingLanguage
    @State private var query = ""
    @State private var adding = false
    var body: some View {
        List(store.catalog.filter { $0.matches(query) }.sorted { $0.name(language).localizedStandardCompare($1.name(language)) == .orderedAscending }) { exercise in
            NavigationLink { ExerciseDetailView(store: store, exercise: exercise, language: language) } label: {
                VStack(alignment: .leading) {
                    Text(exercise.name(language))
                    Text(exercise.unit.label(language)).font(.caption).foregroundStyle(Color.secondaryText)
                }
            }.accessibilityIdentifier("exercise-" + exercise.id)
        }
        .searchable(text: $query, prompt: language.text("Search exercises", "Որոնել վարժություններ"))
        .navigationTitle(language.text("Exercises", "Վարժություններ"))
        .toolbar { Button(language.text("Add exercise", "Ավելացնել վարժություն"), systemImage: "plus") { adding = true } }
        .sheet(isPresented: $adding) { ExerciseEditor(store: store, exercise: nil, language: language) }
    }
}

@MainActor
struct ExerciseDetailView: View {
    @ObservedObject var store: WorkoutStore
    let exercise: ExerciseDefinition
    let language: TrainingLanguage
    @State private var editing = false
    @State private var deleting = false
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let current = store.catalog.first { $0.id == exercise.id } ?? exercise
        let custom = store.data.records("exercises")[exercise.id] ?? .null
        List {
            Section { Text(current.unit.label(language)) }
            ExercisePreferencesSection(store: store, exercise: current, language: language)
            if let profile = store.profiles[exercise.id] {
                ForEach(profile.frames, id: \.self) { frame in
                    if let image = bundledImage(frame) { Image(uiImage: image).resizable().scaledToFit().accessibilityLabel(current.name(language)) }
                }
                let form = language.text(profile.formEn, profile.formHy)
                let mistakes = language.text(profile.mistakesEn, profile.mistakesHy)
                if !form.isEmpty { Section(language.text("Technique", "Կատարման տեխնիկա")) { Text(form) } }
                if !mistakes.isEmpty { Section(language.text("Common mistakes", "Տարածված սխալներ")) { Text(mistakes) } }
                if let url = URL(string: profile.video), url.scheme == "https" { Link(language.text("Watch demonstration", "Դիտել կատարումը"), destination: url) }
                if !profile.frames.isEmpty {
                    Section(language.text("Image credits", "Պատկերների աղբյուրներ")) {
                        Link("RepDB · source and license", destination: URL(string: "https://github.com/RepDB/exercise-dataset/tree/240f80216db18050f19d9cd8402ca126476d2b96")!)
                        Link("Open Exercise Illustrations · source and license", destination: URL(string: "https://github.com/hitmanrepo/open-exercise-illustrations/tree/2786aefa4b36a08faeca8114e0d1eb0af3ef6732")!)
                    }.font(.caption)
                }
            }
            if let note = custom["note"].string, !note.isEmpty { Section(language.text("Notes", "Նշումներ")) { Text(note) } }
            if let media = custom["media"].string, let url = URL(string: media), url.scheme == "https" { Link(language.text("Exercise media", "Վարժության մեդիա"), destination: url) }
            Section(language.text("History", "Պատմություն")) {
                ForEach(store.completed.filter { $0.exercises.contains { $0.definition.id == exercise.id } }) { workout in
                    NavigationLink { WorkoutDetailView(store: store, workoutID: workout.id, language: language) } label: { Text(workout.startedAt, format: .dateTime.day().month().year()) }
                }
            }
            if store.data.records("exercises")[exercise.id] != nil {
                Button(language.text("Remove custom definition", "Հեռացնել անհատական սահմանումը"), role: .destructive) { deleting = true }
            }
        }
        .navigationTitle(current.name(language))
        .toolbar { Button(language.text("Edit", "Խմբագրել")) { editing = true } }
        .sheet(isPresented: $editing) { ExerciseEditor(store: store, exercise: current, language: language) }
        .confirmationDialog(language.text("Remove this definition? Workout history will be kept.", "Հեռացնե՞լ սահմանումը։ Մարզումների պատմությունը կպահպանվի։"), isPresented: $deleting, titleVisibility: .visible) {
            Button(language.text("Remove", "Հեռացնել"), role: .destructive) {
                if store.updateData({ $0.setRecord(nil, id: exercise.id, collection: "exercises") }) { dismiss() }
            }
        }
    }
    private func bundledImage(_ name: String) -> UIImage? {
        let path = name as NSString
        guard !name.contains("/"), let url = Bundle.main.url(forResource: path.deletingPathExtension, withExtension: path.pathExtension), let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }
}

@MainActor
struct ExerciseEditor: View {
    @ObservedObject var store: WorkoutStore
    let exercise: ExerciseDefinition?
    let language: TrainingLanguage
    @State private var name = ""
    @State private var armenian = ""
    @State private var unit = ExerciseUnit.reps
    @State private var note = ""
    @State private var media = ""
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Form {
                TextField(language.text("Name", "Անուն"), text: $name)
                TextField(language.text("Armenian name", "Հայերեն անուն"), text: $armenian)
                Picker(language.text("Unit", "Չափման միավոր"), selection: $unit) {
                    ForEach([ExerciseUnit.reps, .side, .s, .m], id: \.rawValue) { Text($0.label(language)).tag($0) }
                }
                TextField(language.text("Notes", "Նշումներ"), text: $note, axis: .vertical)
                TextField(language.text("Media link · https", "Մեդիայի հղում · https"), text: $media).keyboardType(.URL).textInputAutocapitalization(.never)
                if let error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle(language.text("Exercise", "Վարժություն"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Չեղարկել")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Պահպանել")) { save() } }
            }
            .onAppear {
                name = exercise?.en ?? ""; armenian = exercise?.hy ?? ""; unit = exercise?.unit ?? .reps
                if let id = exercise?.id { let record = store.data.records("exercises")[id]; note = record?["note"].string ?? ""; media = record?["media"].string ?? "" }
            }
        }
    }
    private func save() {
        do {
            let id = exercise?.id ?? "custom-" + UUID().uuidString.lowercased()
            let record = try ExerciseLibraryService().record(name: name, armenian: armenian, unit: unit, note: note, media: media, original: store.data.records("exercises")[id] ?? .null)
            if store.updateData({ $0.setRecord(record, id: id, collection: "exercises") }) { dismiss() }
            else { error = store.errorMessage }
        } catch { self.error = error.localizedDescription }
    }
}
