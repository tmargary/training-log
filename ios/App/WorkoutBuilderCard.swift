import SwiftUI
import TrainingCore
import UIKit

/// Who builds today's workout. All three start from the same choices above and fill the same workout below.
struct WorkoutBuilderCard: View {
    let store: WorkoutStore
    @Bindable var model: PlanningViewModel
    let language: TrainingLanguage
    /// The choices the copied request was written for.
    @State private var copied: WorkoutCheckIn?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(language.text("Build it with", "Ինչով կազմել")).font(.headline)
            Picker(language.text("Build it with", "Ինչով կազմել"), selection: $model.creator) {
                Text(language.text("Algorithm", "Ալգորիթմ")).tag(PlanningViewModel.Creator.algorithm)
                Text(language.text("Apple AI", "Apple ԱԲ")).tag(PlanningViewModel.Creator.apple)
                Text(language.text("Other AI", "Այլ ԱԲ")).tag(PlanningViewModel.Creator.other)
            }.pickerStyle(.segmented).accessibilityIdentifier("creator")
            Text(description).font(.subheadline).foregroundStyle(Color.secondaryText)
            switch model.creator {
            case .algorithm: EmptyView()
            case .apple: apple
            case .other: other
            }
        }
        .card()
        .sensoryFeedback(.success, trigger: copied) { _, new in new != nil }
    }

    private var description: String {
        switch model.creator {
        case .algorithm: language.text("Ready at once, and changes as you change your choices.", "Պատրաստ է անմիջապես և փոխվում է ընտրություններիդ հետ։")
        case .apple: language.text("The AI on your iPhone. Nothing is sent away.", "Քո iPhone-ի ԱԲ-ն։ Ոչինչ չի ուղարկվում։")
        case .other: language.text("Claude or another AI app, in two steps.", "Claude կամ այլ ԱԲ հավելված՝ երկու քայլով։")
        }
    }

    @ViewBuilder
    private var apple: some View {
        Button { Task { await model.createWithAI(data: store.data) { store.exercise($0)?.name(.en) ?? $0 } } } label: {
            if model.isAsking { ProgressView().frame(maxWidth: .infinity, minHeight: 44) }
            else { WideButtonLabel(title: model.ai == nil ? language.text("Create workout", "Կազմել մարզումը") : language.text("Create another", "Կազմել նորը"), systemImage: "sparkles") }
        }
        .buttonStyle(.borderedProminent).tint(.prominentFill).disabled(model.isAsking).accessibilityIdentifier("create-with-ai")
        if let problem = model.problem { caution(explain(problem)) }
        else if model.failed { caution(language.text("The AI could not build it. Try again, or use the algorithm.", "ԱԲ-ն չկարողացավ կազմել։ Փորձիր նորից կամ ընտրիր ալգորիթմը։")) }
        else if let reason = model.ai?.reason { Text(reason).font(.subheadline).accessibilityIdentifier("ai-reason") }
        rules
    }

    @ViewBuilder
    private var other: some View {
        step(1, language.text("Copy your request and paste it in the AI app", "Պատճենիր խնդրանքը և տեղադրիր ԱԲ հավելվածում"))
        Button {
            UIPasteboard.general.string = store.briefing(today: model.checkIn)
            copied = model.checkIn
        } label: {
            WideButtonLabel(title: copied == model.checkIn ? language.text("Copied", "Պատճենված է") : language.text("Copy request", "Պատճենել խնդրանքը"),
                            systemImage: copied == model.checkIn ? "checkmark" : "doc.on.doc")
        }
        .buttonStyle(.borderedProminent).tint(.prominentFill).accessibilityIdentifier("copy-briefing")
        Text(language.text("Includes the choices above, your goal, body weight and past 7 days.", "Ներառում է վերևի ընտրությունները, նպատակդ, քաշդ և վերջին 7 օրը։"))
            .font(.caption).foregroundStyle(Color.secondaryText)
        step(2, language.text("Copy the code block of its answer and paste it here", "Պատճենիր պատասխանի կոդի հատվածը և տեղադրիր այստեղ"))
        // UI tests cannot put text on the pasteboard for the system's button.
        if let data = UITestSupport.importFile {
            Button(language.text("Paste", "Տեղադրել"), systemImage: "doc.on.clipboard") { model.receive(String(decoding: data, as: UTF8.self), catalog: store.catalog) }
                .buttonStyle(.bordered).accessibilityIdentifier("paste-session")
        } else {
            PasteButton(payloadType: String.self) { strings in
                let text = strings.joined(separator: "\n")
                Task { @MainActor in model.receive(text, catalog: store.catalog) }
            }.accessibilityIdentifier("paste-session")
        }
        if model.importFailed {
            caution(language.text("No workout found in that. Copy the code block of the answer, or ask the AI to end with one.",
                                  "Դրանում մարզում չգտնվեց։ Պատճենիր պատասխանի կոդի հատվածը կամ խնդրիր ԱԲ-ին ավարտել դրանով։"))
        }
        if let unknown = model.imported?.unknown, !unknown.isEmpty {
            caution(language.text("Left out, not in your library: ", "Բաց թողնված՝ գրադարանում չկան՝ ") + unknown.joined(separator: ", "))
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
    func briefing(today: WorkoutCheckIn) -> String {
        let trained = Set(completed.flatMap(\.exercises).map(\.definition.id))
        let listed = catalog.filter { bundledExercises.contains($0) || trained.contains($0.id) || isOwn($0.id) }
        return SessionExchange.briefing(data: data, exercises: listed, today: today) { id in
            MuscleNames.order.filter { profile(for: id)?.roles[$0] == 1 }
        }
    }
}
