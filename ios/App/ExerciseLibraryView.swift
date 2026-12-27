import SwiftUI
import TrainingCore

@MainActor
struct ExerciseLibraryView<Header: View>: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @ViewBuilder let header: Header
    @State private var filter = ExerciseFilter()
    @State private var adding = false
    @State private var findingDuplicates = false
    @State private var classifying = false
    @State private var destination: TrainingDestination?
    @Namespace private var zoom
    var body: some View {
        List {
            header
            // Results of a search take the place of the body.
            if filter.query.isEmpty { Section { MusclePicker(muscle: $filter.muscle, language: language) } }
            let exercises = store.exercises(matching: filter, language)
            RecentExercisesSection(exercises: store.recent(among: exercises), language: language) { row($0, prefix: "recent-exercise-") }
            Section(filter.libraryTitle(language)) {
                if exercises.isEmpty { ContentUnavailableView.search(text: filter.query) }
                ForEach(exercises) { row($0, prefix: "exercise-") }
            }
        }
        .searchable(text: $filter.query, prompt: language.text("Search exercises", "Որոնել վարժություններ"))
        .navigationTitle(language.text("Exercises", "Վարժություններ")).compactLargeTitle()
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(language.text("Add exercise", "Ավելացնել վարժություն"), systemImage: "plus") { adding = true }
            }
            ToolbarItem(placement: .secondaryAction) {
                Button(language.text("Duplicate exercises", "Կրկնվող վարժություններ"), systemImage: "arrow.triangle.merge") { findingDuplicates = true }
            }
            ToolbarItem(placement: .secondaryAction) {
                Button(language.text("Exercises without muscles", "Վարժություններ առանց մկանների"), systemImage: "figure.arms.open") { classifying = true }
            }
            ToolbarItem(placement: .secondaryAction) {
                ExportLink(title: language.text("Export exercise list", "Արտահանել վարժությունների ցանկը"), file: .exerciseList(store))
            }
        }
        .navigationDestination(isPresented: $findingDuplicates) { DuplicateExercisesView(store: store, language: language) }
        .navigationDestination(isPresented: $classifying) { UnclassifiedExercisesView(store: store, language: language) }
        .opensTraining($destination, store: store, language: language)
        .sheet(isPresented: $adding) { ExerciseEditor(store: store, exercise: nil, language: language) { destination = .exercise($0) } }
    }

    /// An exercise can be in both sections, so the prefix also tells their pictures apart for the transition.
    private func row(_ exercise: ExerciseDefinition, prefix: String) -> some View {
        NavigationLink {
            ExerciseDetailView(store: store, exercise: exercise, language: language).zoomDestination(prefix + exercise.id, in: zoom)
        } label: {
            ExerciseRow(exercise: exercise, profile: store.profiles[exercise.id], language: language, zoom: zoom, zoomID: prefix + exercise.id)
        }.accessibilityIdentifier(prefix + exercise.id)
    }
}

@MainActor
struct ExerciseDetailView: View {
    let store: WorkoutStore
    let exercise: ExerciseDefinition
    let language: TrainingLanguage
    @State private var editing = false
    @State private var deleting = false
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let current = store.exercise(exercise.id) ?? exercise
        let custom = store.data.records("exercises")[exercise.id] ?? .null
        List {
            Section {
                if let frames = store.profiles[exercise.id]?.frames, !frames.isEmpty {
                    ExerciseTechniqueImage(title: current.name(language), names: frames,
                                           playLabel: language.text("Play movement", "Ցուցադրել շարժումը"), pauseLabel: language.text("Pause movement", "Դադարեցնել շարժումը"))
                        .listRowInsets(EdgeInsets())
                    if let source = store.data.pictureSource(of: exercise.id).flatMap(store.exercise) { BorrowedPicturesNote(exercise: source, language: language) }
                }
                if current.unit != .reps { LabeledContent(language.text("Counted in", "Չափվում է"), value: current.unit.label(language)) }
                if let profile = store.profile(for: exercise.id), !profile.roles.isEmpty { muscles(TrainingFocus([(profile, 1)]).roles) }
                else if store.isOwn(exercise.id) {
                    Button(language.text("Choose the muscles it trains", "Ընտրել մարզվող մկանները"), systemImage: "figure.arms.open") { editing = true }
                        .accessibilityIdentifier("choose-muscles")
                }
            }
            ExerciseTrendSection(store: store, exercise: current, language: language)
            ExerciseHistorySection(store: store, exercise: current, language: language)
            if let profile = store.profiles[exercise.id] {
                let form = language.text(profile.formEn, profile.formHy)
                let mistakes = language.text(profile.mistakesEn, profile.mistakesHy)
                if !form.isEmpty { Section(language.text("Technique", "Կատարման տեխնիկա")) { Text(form) } }
                if !mistakes.isEmpty { Section(language.text("Common mistakes", "Տարածված սխալներ")) { Text(mistakes) } }
                ExercisePreferencesSection(store: store, exercise: current, language: language)
                if let url = URL(string: profile.video), url.scheme == "https" { Link(language.text("Watch demonstration", "Դիտել կատարումը"), destination: url) }
                if !profile.frames.isEmpty, !store.isOwn(exercise.id) || store.data.pictureSource(of: exercise.id) != nil {
                    Section(language.text("Image credits", "Պատկերների աղբյուրներ")) {
                        Link("RepDB · source and license", destination: URL(string: "https://github.com/RepDB/exercise-dataset/tree/240f80216db18050f19d9cd8402ca126476d2b96")!)
                        Link("Open Exercise Illustrations · source and license", destination: URL(string: "https://github.com/hitmanrepo/open-exercise-illustrations/tree/2786aefa4b36a08faeca8114e0d1eb0af3ef6732")!)
                    }.font(.caption)
                }
            }
            if let note = custom["note"].string, !note.isEmpty { Section(language.text("Notes", "Նշումներ")) { Text(note) } }
            if let media = custom["media"].string, let url = URL(string: media), url.scheme == "https" { Link(language.text("Exercise media", "Վարժության մեդիա"), destination: url) }
            if store.profiles[exercise.id] == nil { ExercisePreferencesSection(store: store, exercise: current, language: language) }
            if store.isOwn(exercise.id) { MergeExerciseButton(store: store, exercise: current, language: language) { dismiss() } }
            if store.data.records("exercises")[exercise.id] != nil {
                Button(language.text("Remove custom definition", "Հեռացնել անհատական սահմանումը"), role: .destructive) { deleting = true }
            }
        }
        .navigationTitle(current.name(language))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { Button(language.text("Edit", "Խմբագրել")) { editing = true } }
        .sheet(isPresented: $editing) { ExerciseEditor(store: store, exercise: current, language: language) }
        .confirmationDialog(language.text("Remove this definition? Workout history will be kept.", "Հեռացնե՞լ սահմանումը։ Մարզումների պատմությունը կպահպանվի։"), isPresented: $deleting, titleVisibility: .visible) {
            Button(language.text("Remove", "Հեռացնել"), role: .destructive) {
                if store.updateData({ $0.setRecord(nil, id: exercise.id, collection: "exercises") }) { dismiss() }
            }
        }
    }

    private func muscles(_ roles: [String: Double]) -> some View {
        AdaptiveRow {
            BodyThumbnail(roles: roles, width: 130, language: language)
            VStack(alignment: .leading, spacing: 10) {
                ForEach([true, false], id: \.self) { isPrimary in
                    let names = MuscleNames.order.filter { roles[$0] == (isPrimary ? 2 : 1) }.map { MuscleNames.name($0, language) }
                    if !names.isEmpty {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Circle().fill(isPrimary ? Color.mint : .orange).frame(width: 8, height: 8)
                                Text(MuscleRole.name(isPrimary, language)).font(.caption).foregroundStyle(Color.secondaryText)
                            }
                            Text(names.joined(separator: ", ")).font(.subheadline.weight(.semibold))
                        }.accessibilityElement(children: .combine)
                    }
                }
            }
        }.padding(.vertical, 6)
    }
}

/// Adds an exercise the app doesn't know, or edits one. Exercises of the app keep their names.
@MainActor
struct ExerciseEditor: View {
    let store: WorkoutStore
    let exercise: ExerciseDefinition?
    let language: TrainingLanguage
    /// Receives the saved exercise, or a known one that was chosen instead.
    let chosen: ((ExerciseDefinition) -> Void)?
    @State private var name: String
    @State private var armenian = ""
    @State private var unit = ExerciseUnit.reps
    @State private var note = ""
    @State private var media = ""
    @State private var muscles: [String: Double] = [:]
    @State private var pictures: [String] = []
    /// The app's exercise whose pictures stand in for own ones.
    @State private var picturesOf: String?
    @State private var similar: [ExerciseMatcher.Match] = []
    /// The known exercise that the language model takes the name for.
    @State private var same: ExerciseDefinition?
    @State private var closest: ExerciseDefinition?
    @State private var filled = ExerciseDetails()
    /// The name the language model is thinking about.
    @State private var checking: String?
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss

    init(store: WorkoutStore, exercise: ExerciseDefinition?, name: String = "", language: TrainingLanguage, chosen: ((ExerciseDefinition) -> Void)? = nil) {
        self.store = store
        self.exercise = exercise
        self.language = language
        self.chosen = chosen
        _name = State(initialValue: name)
    }

    private var canRename: Bool { exercise.map { store.isOwn($0.id) } ?? true }
    /// Another exercise already has this name.
    private var isTaken: Bool { similar.first?.score == 1 }
    /// What the user sees of the exercise's details, whether filled in or chosen.
    private var details: ExerciseDetails {
        get { ExerciseDetails(muscles: muscles, unit: unit, picturesOf: picturesOf) }
        nonmutating set { muscles = newValue.muscles; unit = newValue.unit; picturesOf = newValue.picturesOf }
    }
    /// Known exercises to offer, the one that the name means first.
    private var known: [ExerciseDefinition] { [same].compactMap(\.self) + similar.map(\.link.target).filter { $0 != same } }

    var body: some View {
        NavigationStack {
            Form {
                if canRename {
                    Section {
                        TextField(language.text("Name", "Անուն"), text: $name).accessibilityIdentifier("exercise-name")
                        TextField(language.text("Armenian name", "Հայերեն անուն"), text: $armenian)
                    }
                    if checking != nil {
                        Section {
                            HStack(spacing: 10) {
                                ProgressView()
                                Text(language.text("Checking your exercises…", "Ստուգում ենք վարժություններդ…")).foregroundStyle(Color.secondaryText)
                            }.accessibilityElement(children: .combine)
                        }
                    }
                    if !known.isEmpty { knownExercises }
                    if exercise == nil, let closest, !isTaken { Section { filledNote(closest) } }
                    Section {
                        // An exercise that is being edited is only filled in on request.
                        if exercise != nil, let closest, muscles.isEmpty || (pictures.isEmpty && picturesOf == nil) {
                            Button(language.text("Same as “\(closest.name(language))”", "Ինչպես «\(closest.name(language))»-ը"), systemImage: "wand.and.stars") {
                                let model = details(of: closest)
                                if muscles.isEmpty { muscles = model.muscles }
                                if pictures.isEmpty, picturesOf == nil { picturesOf = model.picturesOf }
                            }.accessibilityIdentifier("copy-muscles")
                        }
                        MuscleRolePicker(muscles: $muscles, language: language)
                    } header: { Text(language.text("Muscles", "Մկաններ")) } footer: {
                        Text(language.text("Tap a muscle once for primary, twice for assisting. They count on the body map and in your weekly goals.",
                                           "Հպիր մկանին մեկ անգամ՝ հիմնական, երկու անգամ՝ օժանդակ։ Դրանք հաշվվում են մարմնի քարտեզում և շաբաթական նպատակներում։"))
                    }
                    ExercisePicturesEditor(pictures: $pictures, source: $picturesOf, store: store, language: language)
                } else if let exercise { LabeledContent(language.text("Name", "Անուն"), value: exercise.name(language)) }
                Section {
                    if canRename {
                        Picker(language.text("Unit", "Չափման միավոր"), selection: $unit) {
                            ForEach([ExerciseUnit.reps, .side, .s, .m], id: \.rawValue) { Text($0.label(language)).tag($0) }
                        }
                    }
                    TextField(language.text("Notes", "Նշումներ"), text: $note, axis: .vertical)
                    TextField(language.text("Media link · https", "Մեդիայի հղում · https"), text: $media).keyboardType(.URL).textInputAutocapitalization(.never)
                }
                if let error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle(exercise == nil ? language.text("New exercise", "Նոր վարժություն") : language.text("Exercise", "Վարժություն"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Չեղարկել")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(language.text("Save", "Պահպանել")) { save() }.disabled(canRename && (isTaken || name.trimmingCharacters(in: .whitespaces).isEmpty))
                        .accessibilityIdentifier("save-exercise")
                }
            }
            .onAppear {
                guard let exercise else { return }
                let record = store.data.records("exercises")[exercise.id]
                name = exercise.en; armenian = exercise.hy; unit = exercise.unit
                note = record?["note"].string ?? ""; media = record?["media"].string ?? ""
                muscles = store.data.chosenMuscles(of: exercise.id)
                pictures = store.data.chosenPictures(of: exercise.id)
                picturesOf = store.data.pictureSource(of: exercise.id)
            }
            .task(id: name) { await recognise() }
            .motion(Motion.enter, value: known)
            .motion(Motion.enter, value: checking)
        }
    }

    private var knownExercises: some View {
        Section {
            ForEach(known) { known in
                if let chosen {
                    Button { dismiss(); chosen(known) } label: {
                        ExerciseRow(exercise: known, profile: store.profiles[known.id], language: language)
                    }.accessibilityIdentifier("known-exercise")
                } else { ExerciseRow(exercise: known, profile: store.profiles[known.id], language: language) }
            }
        } header: {
            Text(isTaken || same != nil ? language.text("Already in the app", "Արդեն կա հավելվածում") : language.text("Similar exercises", "Նման վարժություններ"))
        } footer: {
            if let same, !isTaken {
                Text(language.text("“\(same.name(language))” looks like the same exercise. Save yours only if it is a different one.",
                                   "«\(same.name(language))» վարժությունը կարծես նույնն է։ Պահպանիր քոնը, միայն եթե այն ուրիշ է։"))
            } else if isTaken { Text(language.text("This name is taken. Use the exercise above.", "Այս անունն արդեն կա։ Օգտագործիր վերևի վարժությունը։")).foregroundStyle(Color.caution) }
        }
    }

    private func filledNote(_ closest: ExerciseDefinition) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(language.text("Filled in from a similar exercise", "Լրացված է նման վարժությունից")).font(.subheadline.weight(.semibold))
                Text(closest.name(language) + language.text(". Check the muscles, pictures and unit below.", "։ Ստուգիր մկանները, նկարները և չափման միավորը։"))
                    .font(.footnote).foregroundStyle(Color.secondaryText)
            }
        } icon: { Image(systemName: "wand.and.stars").foregroundStyle(Color.brand) }
            .accessibilityElement(children: .combine).accessibilityIdentifier("filled-in")
    }

    /// First compares names, then asks the language model about a new exercise. Without the model the first answer stays.
    private func recognise() async {
        // Waits for a pause in typing. A newer name cancels this one.
        guard canRename, (try? await Task.sleep(for: .milliseconds(250))) != nil else { return }
        let names = [name, armenian].map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        let recognition = store.recognition(except: exercise?.id)
        // A new exercise counts like the closest one, unless the user chose a unit.
        let chosenUnit = exercise != nil || unit != filled.unit ? unit : nil
        let found = try? await inBackground {
            let closest = recognition.closest(to: names)
            return (recognition.similar(to: names, unit: chosenUnit ?? closest?.unit ?? .reps), closest)
        }
        guard !Task.isCancelled else { return }
        same = nil
        similar = found?.0 ?? []
        fill(from: found?.1)
        guard exercise == nil, !isTaken, name.count > 2, (try? await Task.sleep(for: .milliseconds(600))) != nil else { return }
        let asked = name
        checking = asked
        // A newer name may be under way by the time this one ends.
        defer { if checking == asked { checking = nil } }
        guard let result = try? await ExerciseRecognitionModel.recognise(names, with: recognition), !Task.isCancelled else { return }
        same = result.same
        fill(from: result.closest)
    }

    /// Fills in a new exercise from the closest one. What the user has changed stays.
    private func fill(from closest: ExerciseDefinition?) {
        self.closest = closest
        guard exercise == nil else { return }
        let new = closest.map(details(of:)) ?? ExerciseDetails()
        details = details.replacing(filled, with: new)
        filled = new
    }

    private func details(of model: ExerciseDefinition) -> ExerciseDetails {
        ExerciseDetails(muscles: store.profiles[model.id]?.roles ?? [:], unit: model.unit, picturesOf: model.id)
    }

    private func save() {
        do {
            let id = exercise?.id ?? "custom-" + UUID().uuidString.lowercased()
            let record = try ExerciseLibraryService().record(name: name, armenian: armenian, unit: unit, note: note, media: media, muscles: muscles, pictures: pictures, picturesOf: pictures.isEmpty ? picturesOf : nil, original: store.data.records("exercises")[id] ?? .null)
            guard store.updateData({ $0.setRecord(record, id: id, collection: "exercises") }) else { error = store.errorMessage; return }
            dismiss()
            if let saved = store.exercise(id) { chosen?(saved) }
        } catch { self.error = error.userMessage }
    }
}

/// What a new exercise takes over from a similar one.
struct ExerciseDetails: Equatable {
    var muscles: [String: Double] = [:]
    var unit = ExerciseUnit.reps
    /// The exercise whose pictures it shows.
    var picturesOf: String?

    /// Swaps in new details wherever the old ones are still untouched.
    func replacing(_ old: Self, with new: Self) -> Self {
        ExerciseDetails(muscles: muscles == old.muscles ? new.muscles : muscles, unit: unit == old.unit ? new.unit : unit,
                        picturesOf: picturesOf == old.picturesOf ? new.picturesOf : picturesOf)
    }
}
