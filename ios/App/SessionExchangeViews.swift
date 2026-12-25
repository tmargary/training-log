import SwiftUI
import TrainingCore
import UniformTypeIdentifiers

/// A session on its way in, with the words it was read from.
struct IncomingWorkout: Identifiable {
    let id = UUID()
    let text: String
}

/// Planning with an AI outside the app: send it the briefing, bring its answer back.
struct OtherAICard: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    /// Leaves the plan screen for the workout that was started.
    let started: () -> Void
    @State private var incoming: IncomingWorkout?
    @State private var briefing: String?
    @State private var isPicking = false
    @State private var unreadable = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(language.text("Plan with another AI", "Պլանավորել այլ ԱԲ-ով")).font(.headline)
            if let briefing {
                ShareLink(item: briefing) { Label(language.text("Send my training to an AI", "Ուղարկել մարզումներս ԱԲ-ին"), systemImage: "square.and.arrow.up").frame(minHeight: 44) }
                    .accessibilityIdentifier("send-briefing")
            }
            HStack {
                Button {
                    // UI tests cannot drive the system's file picker.
                    if let data = UITestSupport.importFile { incoming = IncomingWorkout(text: String(decoding: data, as: UTF8.self)) }
                    else { isPicking = true }
                } label: { Label(language.text("Import from Files", "Ներմուծել Ֆայլերից"), systemImage: "folder").frame(minHeight: 44) }
                    .accessibilityIdentifier("import-session")
                Spacer()
                PasteButton(payloadType: String.self) { strings in
                    let text = strings.joined(separator: "\n")
                    Task { @MainActor in incoming = IncomingWorkout(text: text) }
                }.accessibilityIdentifier("paste-session")
            }
            if unreadable { Text(language.text("That file could not be read.", "Ֆայլը չհաջողվեց կարդալ։")).font(.subheadline).foregroundStyle(Color.caution) }
            Text(language.text("Sends your goal, preferences, body weight and the past 7 days to the app you choose. Save its answer as a file and import it, or copy and paste it.",
                               "Ընտրած հավելվածին ուղարկվում են նպատակդ, նախընտրություններդ, մարմնի քաշը և վերջին 7 օրը։ Պահիր պատասխանը որպես ֆայլ և ներմուծիր, կամ պատճենիր և տեղադրիր։"))
                .font(.caption).foregroundStyle(Color.secondaryText)
        }
        .card()
        .task(id: store.data) { briefing = store.briefing() }
        .fileImporter(isPresented: $isPicking, allowedContentTypes: [.json, .text]) { result in
            let text = (try? result.get()).flatMap(Self.text)
            unreadable = text == nil
            if let text { incoming = IncomingWorkout(text: text) }
        }
        .sheet(item: $incoming) { IncomingWorkoutView(store: store, incoming: $0, language: language, started: started) }
    }

    private static func text(_ url: URL) -> String? {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size <= 200_000 else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }
}

/// What was read from an answer, to look over before starting it.
struct IncomingWorkoutView: View {
    let store: WorkoutStore
    let incoming: IncomingWorkout
    let language: TrainingLanguage
    var started: () -> Void = {}
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let read = SessionExchange.parse(incoming.text).map { (session: $0, made: SessionExchange.plan($0, catalog: store.catalog)) }
        NavigationStack {
            List {
                if let read, !read.made.plan.items.isEmpty {
                    Section {
                        ForEach(read.made.plan.items) { PlannedExerciseRow(store: store, item: $0, language: language) }
                    } header: {
                        Text(read.session.title.isEmpty ? language.minutes(read.made.plan.minutes) : read.session.title + " · " + language.minutes(read.made.plan.minutes))
                    }
                    if !read.made.unknown.isEmpty {
                        Section(language.text("Left out: not in your library", "Բաց թողնված՝ գրադարանում չկան")) {
                            ForEach(Array(read.made.unknown.enumerated()), id: \.offset) { Text($0.element) }
                        }
                    }
                    Section {
                        Button { if store.start(read.made.plan) { dismiss(); started() } } label: {
                            WideButtonLabel(title: language.text("Start workout", "Սկսել մարզումը"), systemImage: "play.fill")
                        }
                        .disabled(store.active != nil).accessibilityIdentifier("start-imported-workout")
                    } footer: {
                        if store.active != nil { Text(language.text("Finish the current workout first.", "Նախ ավարտիր ընթացիկ մարզումը։")) }
                    }
                } else {
                    ContentUnavailableView(language.text("No workout found", "Մարզում չգտնվեց"), systemImage: "questionmark.text.page",
                                           description: Text(language.text("The answer needs the JSON block that the briefing asks for. Ask the AI to include it.",
                                                                           "Պատասխանում պետք է լինի խնդրված JSON հատվածը։ Խնդրիր ԱԲ-ին ավելացնել այն։")))
                }
            }
            .navigationTitle(language.text("Imported workout", "Ներմուծված մարզում")).navigationBarTitleDisplayMode(.inline)
            .toolbar { Button(language.text("Close", "Փակել")) { dismiss() } }
        }
    }
}

extension WorkoutStore {
    /// The app's own exercises, the user's and the ones trained before: enough to choose from, short enough to send.
    func briefing() -> String {
        let trained = Set(completed.flatMap(\.exercises).map(\.definition.id))
        let listed = catalog.filter { bundledExercises.contains($0) || trained.contains($0.id) || isOwn($0.id) }
        return SessionExchange.briefing(data: data, exercises: listed) { id in
            MuscleNames.order.filter { profile(for: id)?.roles[$0] == 1 }
        }
    }
}
