import SwiftUI
import TrainingCore
import UniformTypeIdentifiers

/// Who builds today's workout. All three start from the same choices above and fill the same workout below.
struct WorkoutBuilderCard: View {
    let store: WorkoutStore
    @Bindable var model: PlanningViewModel
    let language: TrainingLanguage
    @State private var briefing: String?
    @State private var isPicking = false

    private struct Request: Equatable {
        let data: TrainingData
        let checkIn: WorkoutCheckIn
        let isNeeded: Bool
    }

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
        .task(id: Request(data: store.data, checkIn: model.checkIn, isNeeded: model.creator == .other)) {
            if model.creator == .other { briefing = store.briefing(today: model.checkIn) }
        }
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
        step(1, language.text("Send your request", "Ուղարկիր խնդրանքդ"))
        if let briefing {
            ShareLink(item: briefing) { WideButtonLabel(title: language.text("Send to AI app", "Ուղարկել ԱԲ հավելվածին"), systemImage: "square.and.arrow.up") }
                .buttonStyle(.borderedProminent).tint(.prominentFill).accessibilityIdentifier("send-briefing")
        }
        Text(language.text("Includes the choices above, your goal, body weight and past 7 days.", "Ներառում է վերևի ընտրությունները, նպատակդ, քաշդ և վերջին 7 օրը։"))
            .font(.caption).foregroundStyle(Color.secondaryText)
        step(2, language.text("Bring back the answer", "Բեր պատասխանը"))
        HStack {
            PasteButton(payloadType: String.self) { strings in
                let text = strings.joined(separator: "\n")
                Task { @MainActor in model.receive(text, catalog: store.catalog) }
            }.accessibilityIdentifier("paste-session")
            Spacer()
            Button {
                // UI tests cannot drive the system's file picker.
                if let data = UITestSupport.importFile { model.receive(String(decoding: data, as: UTF8.self), catalog: store.catalog) }
                else { isPicking = true }
            } label: { Label(language.text("From Files", "Ֆայլերից"), systemImage: "folder").frame(minHeight: 44) }
                .buttonStyle(.bordered).accessibilityIdentifier("import-session")
        }
        .fileImporter(isPresented: $isPicking, allowedContentTypes: [.json, .text]) { result in
            model.receive((try? result.get()).flatMap(Self.text) ?? "", catalog: store.catalog)
        }
        if model.importFailed {
            caution(language.text("No workout found in that. Copy the AI's whole answer, or ask it to end with the JSON block.",
                                  "Դրանում մարզում չգտնվեց։ Պատճենիր ԱԲ-ի ամբողջ պատասխանը կամ խնդրիր ավարտել JSON հատվածով։"))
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

    private static func text(_ url: URL) -> String? {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size <= 200_000 else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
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
