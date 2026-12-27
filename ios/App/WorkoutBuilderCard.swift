import SwiftUI
import TrainingCore
import UIKit

/// Who builds a workout.
enum WorkoutCreator: Hashable { case algorithm, apple, other }

/// How a request to one of the AIs went.
struct AIBuildState {
    var isAsking = false
    var problem: AIWorkoutModel.Failure?
    var failed = false
    /// Why the model chose this.
    var reason: String?
    /// Nothing usable was pasted.
    var importFailed = false
    /// Names in a pasted answer that no exercise has.
    var unknown: [String] = []

    /// Keeps the reason a model could not answer, in the words the page shows.
    mutating func fail(_ error: any Error) {
        if let failure = error as? AIWorkoutModel.Failure { problem = failure } else { failed = true }
    }
}

/// Today's workout, built by one of the three. All start from the same choices above and fill the same workout below.
struct WorkoutBuilderCard: View {
    let store: WorkoutStore
    @Bindable var model: PlanningViewModel
    let language: TrainingLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(language.text("Build it with", "Ինչով կազմել")).font(.headline)
            WorkoutBuilder(store: store, creator: $model.creator, state: model.state, language: language,
                           createTitle: model.ai == nil ? language.text("Create workout", "Կազմել մարզումը") : language.text("Create another", "Կազմել նորը"),
                           ask: .now(model.checkIn),
                           create: { Task { await model.createWithAI(data: store.data) { store.exercise($0)?.name(.en) ?? $0 } } },
                           receive: { model.receive($0, catalog: store.exchangeCatalog) })
        }
        .card()
    }
}

/// The choice between the algorithm, Apple's model and another AI app, with the steps of the chosen one. It has no
/// container of its own, so it fits a card as well as the rows of a list.
struct WorkoutBuilder: View {
    let store: WorkoutStore
    @Binding var creator: WorkoutCreator
    let state: AIBuildState
    let language: TrainingLanguage
    let createTitle: String
    /// What the other AI is told.
    let ask: SessionExchange.Ask
    var canCreate = true
    let create: () -> Void
    let receive: (String) -> Void
    /// What the copied request was written for.
    @State private var copied: SessionExchange.Ask?

    var body: some View {
        Picker(language.text("Build it with", "Ինչով կազմել"), selection: $creator) {
            Text(language.text("Algorithm", "Ալգորիթմ")).tag(WorkoutCreator.algorithm)
            Text(language.text("Apple AI", "Apple ԱԲ")).tag(WorkoutCreator.apple)
            Text(language.text("Other AI", "Այլ ԱԲ")).tag(WorkoutCreator.other)
        }
        .pickerStyle(.segmented).accessibilityIdentifier("creator")
        .sensoryFeedback(.success, trigger: copied) { _, new in new != nil }
        Text(description).font(.subheadline).foregroundStyle(Color.secondaryText)
        switch creator {
        case .algorithm: EmptyView()
        case .apple: apple
        case .other: other
        }
    }

    private var description: String {
        switch creator {
        case .algorithm: language.text("Ready at once, and changes as you change your choices.", "Պատրաստ է անմիջապես և փոխվում է ընտրություններիդ հետ։")
        case .apple: language.text("The AI on your iPhone. Nothing is sent away.", "Քո iPhone-ի ԱԲ-ն։ Ոչինչ չի ուղարկվում։")
        case .other: language.text("Claude or another AI app, in two steps.", "Claude կամ այլ ԱԲ հավելված՝ երկու քայլով։")
        }
    }

    @ViewBuilder
    private var apple: some View {
        Button(action: create) {
            if state.isAsking { ProgressView().frame(maxWidth: .infinity, minHeight: 44) }
            else { WideButtonLabel(title: createTitle, systemImage: "sparkles") }
        }
        .buttonStyle(.borderedProminent).tint(.prominentFill).disabled(state.isAsking || !canCreate).accessibilityIdentifier("create-with-ai")
        if let problem = state.problem { caution(explain(problem)) }
        else if state.failed { caution(language.text("The AI could not build it. Try again, or use the algorithm.", "ԱԲ-ն չկարողացավ կազմել։ Փորձիր նորից կամ ընտրիր ալգորիթմը։")) }
        else if let reason = state.reason { Text(reason).font(.subheadline).accessibilityIdentifier("ai-reason") }
        rules
    }

    @ViewBuilder
    private var other: some View {
        step(1, language.text("Copy your request and paste it in the AI app", "Պատճենիր խնդրանքը և տեղադրիր ԱԲ հավելվածում"))
        Button {
            UIPasteboard.general.string = store.briefing(for: ask)
            copied = ask
        } label: {
            WideButtonLabel(title: copied == ask ? language.text("Copied", "Պատճենված է") : language.text("Copy request", "Պատճենել խնդրանքը"),
                            systemImage: copied == ask ? "checkmark" : "doc.on.doc")
        }
        .buttonStyle(.borderedProminent).tint(.prominentFill).disabled(!canCreate).accessibilityIdentifier("copy-briefing")
        Text(language.text("Includes the choices above, your goal, body weight and past 7 days.", "Ներառում է վերևի ընտրությունները, նպատակդ, քաշդ և վերջին 7 օրը։"))
            .font(.caption).foregroundStyle(Color.secondaryText)
        step(2, language.text("Copy the code block of its answer and paste it here", "Պատճենիր պատասխանի կոդի հատվածը և տեղադրիր այստեղ"))
        // UI tests cannot put text on the pasteboard for the system's button.
        if let data = UITestSupport.importFile {
            Button(language.text("Paste", "Տեղադրել"), systemImage: "doc.on.clipboard") { receive(String(decoding: data, as: UTF8.self)) }
                .buttonStyle(.bordered).accessibilityIdentifier("paste-session")
        } else {
            PasteButton(payloadType: String.self) { strings in
                let text = strings.joined(separator: "\n")
                Task { @MainActor in receive(text) }
            }.accessibilityIdentifier("paste-session")
        }
        if state.importFailed {
            caution(language.text("No workout found in that. Copy the code block of the answer, or ask the AI to end with one.",
                                  "Դրանում մարզում չգտնվեց։ Պատճենիր պատասխանի կոդի հատվածը կամ խնդրիր ԱԲ-ին ավարտել դրանով։"))
        }
        if !state.unknown.isEmpty {
            caution(language.text("Left out, not in your library: ", "Բաց թողնված՝ գրադարանում չկան՝ ") + state.unknown.joined(separator: ", "))
        }
        rules
    }

    private func step(_ number: Int, _ title: String) -> some View {
        Label(title, systemImage: "\(number).circle.fill").font(.subheadline.weight(.semibold))
    }

    private var rules: some View {
        NavigationLink { CoachingRulesView(store: store, language: language) } label: {
            Label(language.text("Rules it follows", "Կանոնները, որոնց հետևում է"), systemImage: "text.book.closed").font(.subheadline.weight(.semibold)).frame(minHeight: 44)
        }.accessibilityIdentifier("edit-coaching-rules")
    }

    private func caution(_ text: String) -> some View { Text(text).font(.subheadline).foregroundStyle(Color.caution) }

    private func explain(_ failure: AIWorkoutModel.Failure) -> String {
        switch failure {
        case .deviceNotSupported: language.text("This iPhone does not support Apple Intelligence.", "Այս iPhone-ը չի աջակցում Apple Intelligence-ը։")
        case .turnedOff: language.text("Turn on Apple Intelligence in Settings.", "Միացրու Apple Intelligence-ը Կարգավորումներում։")
        case .notReady: language.text("The model is still downloading. Try again later.", "Մոդելը դեռ ներբեռնվում է։ Փորձիր ավելի ուշ։")
        }
    }
}

extension WorkoutStore {
    /// The app's own exercises, the user's and the ones trained before: enough to choose from, short enough to send.
    func briefing(for ask: SessionExchange.Ask) -> String {
        let trained = Set(completed.flatMap(\.exercises).map(\.definition.id))
        let stretches = ask.includesStretching ? Set(Stretching.plannedIDs) : []
        let listed = exchangeCatalog.filter { bundledExercises.contains($0) || trained.contains($0.id) || isOwn($0.id) || stretches.contains($0.id) }
        return SessionExchange.briefing(data: data, exercises: listed, for: ask) { id in
            MuscleNames.order.filter { (profile(for: id)?.roles[$0] ?? 0) == 1 || Stretching.muscles(of: id)[$0] != nil }
        }
    }

    /// The exercises another AI can name: those of the library that were used, and the stretches.
    var exchangeCatalog: [ExerciseDefinition] {
        let listed = Set(catalog.map(\.id))
        return catalog + Stretching.plannedIDs.filter { !listed.contains($0) }.compactMap(exercise)
    }
}
