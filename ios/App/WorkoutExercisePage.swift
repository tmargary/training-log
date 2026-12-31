import SwiftUI
import TrainingCore

/// One exercise of the running workout: its sets, notes and previous sessions.
struct WorkoutExercisePage<Banner: View>: View {
    let store: WorkoutStore
    let model: WorkoutSessionModel
    let session: WorkoutSession
    let exercise: WorkoutExercise
    let language: TrainingLanguage
    @Binding var isTimerCollapsed: Bool
    let replace: () -> Void
    let arrange: () -> Void
    let removeExercise: () -> Void
    /// Opens the exercise to do after this one, or finishes when nothing is left.
    let advance: () -> Void
    @ViewBuilder let banner: Banner
    /// A waiting set chosen by the user instead of the first one.
    @State private var chosen: UUID?
    @State private var editing: SetSelection?
    @State private var editingRest = false
    @State private var showingInfo = false
    @State private var recordBeats = 0
    private let logging = WorkoutLogging()

    /// The set open for logging.
    private var current: UUID? {
        let waiting = exercise.sets.filter { !$0.isLogged }.map(\.id)
        return chosen.flatMap { waiting.contains($0) ? $0 : nil } ?? waiting.first
    }

    var body: some View {
        let record = model.record(of: exercise)
        ScrollViewReader { scroll in
            List {
                banner
                highlights(record)
                Section {
                    ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in row(set, index: index, isRecord: record?.setID == set.id) }
                    Button { store.change { try $0.addSet(to: exercise.id) } } label: {
                        Label(language.text("Add set", "Ավելացնել մոտեցում"), systemImage: "plus")
                    }.accessibilityIdentifier("add-set")
                }
                if exercise.isComplete { Section { nextButton }.listRowBackground(Color.clear).listRowInsets(EdgeInsets()) }
                ExerciseHistorySection(store: store, exercise: exercise.definition, language: language)
                Section {
                    Button { editingRest = true } label: {
                        let rest = logging.restLength(of: exercise)
                        LabeledContent(language.text("Rest between sets", "Հանգիստ մոտեցումների միջև")) { Text(language.clock(rest)).rollingNumber(Double(rest)) }
                            .foregroundStyle(Color.primary)
                    }.accessibilityIdentifier("exercise-rest")
                    NavigationLink {
                        WorkoutNoteEditor(store: store, workoutID: session.id, exerciseID: exercise.id, language: language)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(language.text("Exercise notes", "Վարժության նշումներ"))
                            if let note = exercise.note, !note.isEmpty { Text(note).font(.subheadline).foregroundStyle(Color.secondaryText).lineLimit(3) }
                        }
                    }
                }
            }
            .listSectionSpacing(.compact)
            .contentMargins(.top, 8, for: .scrollContent)
            // Stays in place, so the exercise is named while its sets scroll.
            .safeAreaBar(edge: .top) { header }
            .motion(Motion.enter, value: exercise)
            .motion(Motion.enter, value: current)
            // The keyboard covers the log button, so any scrolling puts it away.
            .scrollDismissesKeyboard(.immediately)
            .collapsesOnScroll($isTimerCollapsed, automaticTarget: current)
            .onChange(of: current, initial: true) { old, id in
                // A page that just opened starts at its set. Moving there would disturb the way it comes in.
                if let id { withAnimation(old == id ? nil : Motion.enter) { scroll.scrollTo(id, anchor: .center) } }
            }
        }
        // Follows the haptic of the logged set, as the trophy lands.
        .task(id: record) {
            guard let set = exercise.sets.first(where: { $0.id == record?.setID }), set.isJustLogged,
                  (try? await Task.sleep(for: .milliseconds(300))) != nil else { return }
            recordBeats += 1
        }
        .sensoryFeedback(.impact(weight: .heavy), trigger: recordBeats)
        .sheet(item: $editing) { SetEditingView(store: store, selection: $0, language: language) }
        .sheet(isPresented: $showingInfo) { ExerciseInfoSheet(store: store, exercise: exercise.definition, language: language) }
        .sheet(isPresented: $editingRest) {
            RestLengthSheet(seconds: logging.restLength(of: exercise), isShared: exercise.groupID != nil, language: language) { seconds in
                store.change { try $0.setRest(seconds, for: exercise.id) }
            }
        }
    }

    @ViewBuilder
    private func row(_ set: WorkoutSet, index: Int, isRecord: Bool) -> some View {
        if set.isLogged {
            let selection = SetSelection(workoutID: session.id, exercise: exercise, set: set, index: index + 1)
            HStack(spacing: 0) {
                // An imported set without readable values is completed first, so its mark opens it like the rest of the row.
                if !set.needsReview { undoButton(set, index: index) }
                Button { editing = selection } label: {
                    LoggedSetRow(set: set, measure: store.measure(of: exercise.definition), language: language, index: index + 1, showsMark: set.needsReview, isRecord: isRecord)
                }
                .buttonStyle(.plain)
            }
            .listRowBackground(isRecord ? RecordRowBackground { set.isJustLogged } : nil)
            .rowActions(language, edit: { editing = selection }, duplicate: set.needsReview ? nil : { duplicate(set) }, delete: { remove(set) })
        } else if set.id == current {
            editor(set, index: index)
                .listRowBackground(Color.cardSurface.overlay(Color.brand.opacity(0.1)))
                .rowActions(language, delete: { remove(set) })
        } else if let planned = model.planned(index, of: exercise) {
            Button { chosen = set.id } label: { WaitingSetRow(planned: planned, language: language) }
                .buttonStyle(.plain).accessibilityIdentifier("waiting-set")
                .rowActions(language, delete: { remove(set) })
        }
    }

    private func undoButton(_ set: WorkoutSet, index: Int) -> some View {
        Button {
            if model.undo(set, in: exercise.id) { chosen = set.id }
        } label: {
            Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Color.success)
                .lands { set.isJustLogged }
                .frame(width: 44, height: 44, alignment: .leading).contentShape(Rectangle())
                // The touch target is larger than the row needs, which keeps logged sets as compact as waiting ones.
                .padding(.vertical, -8).padding(.trailing, -8)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(language.text("Undo set \(index + 1)", "Հետարկել \(language.ordinal(index + 1)) մոտեցումը"))
        .accessibilityIdentifier("undo-set")
    }

    private func editor(_ set: WorkoutSet, index: Int) -> some View {
        let id = exercise.definition.id
        let hold: ((Int) -> Void)? = exercise.definition.unit == .s ? { seconds in
            model.timer.startHold(set.id, seconds: seconds, bothSides: store.profile(for: id)?.bothSides == true, isCardio: Cardio.contains(id))
        } : nil
        let round = model.openRound(from: set.id)
        let logRound = round.isEmpty ? nil : SetEditor.Round(count: round.count) { if !model.isRepeatedTap() { model.logRound(from: set.id) } }
        return SetEditor(language: language, measure: store.measure(of: exercise.definition), timeUnit: store.timeUnit(of: exercise.definition), index: index + 1, total: exercise.sets.count, initial: set,
                         style: model.planned(index, of: exercise)?.style ?? .standard, suggest: { model.suggestion(index, of: exercise, style: $0) }, isNext: true,
                         bar: store.barWeight(for: id), step: store.weightButtonStep(for: id), hold: hold, round: logRound, isFresh: { model.isRepeatedTap() },
                         draft: model.draft(for: set.id), draftChanged: { model.keepDraft($0, for: set.id) }) { weight, amount, rir, style, level in
            guard !model.isRepeatedTap() else { return false }
            return model.log(set.id, in: exercise.id, weight: weight, amount: amount, rir: rir, style: style, level: level)
        }
    }

    /// A record of today and the reason for the suggested weight. They scroll away, unlike the header.
    /// The advice is about weights, so exercises held for time have none.
    @ViewBuilder
    private func highlights(_ record: LiveRecord?) -> some View {
        let advice = model.lacksRIR(exercise)
            ? language.text("The next weight is a big step. Add the RIR of your last set, or do 2 reps more than the range, and the app raises it.",
                            "Հաջորդ քաշը մեծ քայլ է։ Նշիր վերջին մոտեցման RIR-ը կամ վերին սահմանից 2 կրկնություն ավելի արա, և հավելվածը կավելացնի այն։")
            : exercise.definition.unit == .s ? nil : exercise.prescription?.advice(language)
        if record != nil || advice != nil {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    if let record {
                        LiveRecordLabel(record: record, isFresh: exercise.sets.first { $0.id == record.setID }?.isJustLogged == true, language: language)
                            .accessibilityIdentifier("live-record")
                    }
                    if let advice { Text(advice).font(.subheadline).foregroundStyle(Color.secondaryText) }
                }
            }
        }
    }

    private var header: some View {
        HStack {
            Button { showingInfo = true } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(exercise.definition.name(language)) \(Text(Image(systemName: "info.circle")).font(.body).foregroundStyle(Color.brand))")
                        .font(.title3.bold()).foregroundStyle(Color.primary).lineLimit(2)
                    if let target { Text(target).font(.subheadline).foregroundStyle(Color.secondaryText) }
                    if exercise.groupID != nil { Text(language.text("Superset", "Սուպերսեթ")).font(.subheadline.weight(.semibold)).foregroundStyle(Color.brand) }
                }.multilineTextAlignment(.leading).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(language.text("Shows technique", "Ցուցադրում է տեխնիկան")).accessibilityIdentifier("exercise-info")
            Spacer()
            ChangeExerciseButton(exercise: exercise.definition, language: language, action: replace)
            menu
        }
        .padding(.horizontal, 20)
    }

    private var target: String? { store.target(of: exercise, language) }

    private var menu: some View {
        ExerciseOptionsButton(name: exercise.definition.name(language), language: language, options: menuOptions)
    }

    private var menuOptions: [PopoverOption] {
        var options = [PopoverOption(id: "exercise-reorder", title: language.text("Reorder exercises", "Դասավորել վարժությունները"), symbol: "arrow.up.arrow.down",
                                     isEnabled: session.exercises.count > 1, action: arrange)]
        options += store.suggestionOptions(for: exercise.definition, language)
        if exercise.isRepetitionBased {
            options.append(PopoverOption(id: "exercise-drop-set", title: language.text("Add drop set", "Ավելացնել drop-սեթ"), symbol: "arrow.down.to.line") {
                store.change { try $0.addDropSet(to: exercise.id) }
            })
        }
        if exercise.groupID != nil {
            options.append(PopoverOption(id: "exercise-ungroup", title: language.text("Ungroup superset", "Բաժանել սուպերսեթը"), symbol: "rectangle.split.2x1") {
                store.change { try $0.ungroup(exercise.id) }
            })
        } else if let index = session.exercises.firstIndex(where: { $0.id == exercise.id }), session.exercises.indices.contains(index + 1), session.exercises[index + 1].groupID == nil {
            options.append(PopoverOption(id: "exercise-superset", title: language.text("Superset with next", "Սուպերսեթ հաջորդի հետ"), symbol: "link") {
                store.change { try $0.groupWithNext(exercise.id) }
            })
        }
        return options + PopoverOption.order(of: exercise.id, in: session.exercises, language, move: { offset in
            store.change { try $0.moveExercise(exercise.id, by: offset) }
        }, remove: removeExercise)
    }

    private var nextButton: some View {
        let next = model.nextSet?.exercise.definition.name(language)
        return Button(action: advance) {
            WideButtonLabel(title: next.map { language.text("Next: ", "Հաջորդը՝ ") + $0 } ?? language.text("Finish workout", "Ավարտել մարզումը"),
                            systemImage: next == nil ? "flag.checkered" : "arrow.right")
        }
        .buttonStyle(.glassProminent).tint(.prominentFill).accessibilityIdentifier("advance-workout")
    }

    private func duplicate(_ set: WorkoutSet) {
        var copy: UUID?
        if store.change({ copy = try $0.duplicateSet(exerciseID: exercise.id, setID: set.id) }), let copy { model.startRest(after: copy) }
    }

    private func remove(_ set: WorkoutSet) { store.change { try $0.removeSet(exerciseID: exercise.id, setID: set.id) } }
}

/// Technique, muscles and history of an exercise above the running workout. Swiping it down returns to the workout.
struct ExerciseInfoSheet: View {
    let store: WorkoutStore
    let exercise: ExerciseDefinition
    let language: TrainingLanguage
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ExerciseDetailView(store: store, exercise: exercise, language: language)
                .toolbar { ToolbarItem(placement: .cancellationAction) {
                    Button(language.text("Close", "Փակել")) { dismiss() }.accessibilityIdentifier("close-exercise-info")
                } }
        }
        .presentationDragIndicator(.visible)
    }
}
