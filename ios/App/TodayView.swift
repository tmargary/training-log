import SwiftUI
import TrainingCore

@MainActor
struct TodayView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    /// True while the workout sheet hides this screen, so a celebration can wait until it is seen.
    let isCovered: Bool
    let start: () -> Void
    /// The last week whose goal was celebrated, so it happens once.
    @AppStorage("training.celebratedWeek") private var celebratedWeek = ""
    @State private var celebrations = 0
    @State private var dashboard: TrainingDashboard?
    @State private var error: String?
    @State private var planning = PlanningViewModel()
    @State private var weightEditor: MeasurementSelection?
    @State private var destination: TrainingDestination?
    @State private var showingFrequency = false
    @State private var planningAhead = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let summary = WorkoutSummary(sessions: store.workouts)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Group {
                    if let active = store.active { activeWorkout(active) }
                    else { StartWorkoutCard(store: store, model: planning, language: language, open: start) }
                }
                .card(highlighted: true)
                if store.active == nil, let planned = plannedToday { PlannedTodayCard(store: store, planned: planned, language: language, started: start) }
                if let dashboard {
                    if let program = dashboard.program { programCard(program) }
                    else {
                        card {
                            Text(language.text("Past 7 days", "Վերջին 7 օրը")).font(.headline)
                            HStack {
                                metric(summary.completed, language.text("Workouts", "Մարզումներ"))
                                Divider()
                                metric(summary.loggedSets, language.text("Sets", "Մոտեցումներ"))
                            }
                            NavigationLink { TrainingPreferencesView(store: store, language: language) } label: { linkLabel(language.text("Set up training preferences", "Կարգավորել մարզման նախընտրությունները")) }
                        }
                    }
                    coverageCard(dashboard)
                    weightCard(dashboard)
                    if store.data.trainingPreferences.goal == .gain { WeightGainCard(data: store.data, language: language) }
                    if let program = dashboard.program { timelineCard(program) }
                } else if let error { Text(error).foregroundStyle(Color.secondaryText) }
                else { ProgressView().frame(maxWidth: .infinity) }
            }
            .padding(16)
            .motion(Motion.enter, value: dashboard == nil)
        }
        .background(Color.screen)
        // The wordmark stands where other pages have their title, which stays for VoiceOver and the back button.
        .navigationTitle(name).toolbarTitleDisplayMode(.inline).toolbar(removing: .title)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { Wordmark(name: name, scale: 0.5) }.sharedBackgroundVisibility(.hidden)
            ToolbarItem(placement: .topBarTrailing) {
                Button(language.text("Plan ahead", "Պլանավորել առաջիկա օրերը"), systemImage: "calendar") { planningAhead = true }
                    .accessibilityIdentifier("plan-ahead")
            }
        }
        .task(id: store.data) { await refreshLoop() }
        .onChange(of: GoalState(week: reachedWeek, isCovered: isCovered), initial: true) { celebrateGoal() }
        .onChange(of: scenePhase) { if scenePhase == .active { Task { await refresh() } } }
        .opensTraining($destination, store: store, language: language)
        .navigationDestination(isPresented: $showingFrequency) {
            if let dashboard { TrainingFrequencyView(store: store, dashboard: dashboard, language: language) }
        }
        .navigationDestination(isPresented: $planningAhead) { PlanAheadView(store: store, language: language, started: start) }
        .sheet(item: $weightEditor) { selection in MeasurementEditor(store: store, kind: .weights, selection: selection, language: language) }
    }

    /// Today's planned workout, until one is finished today.
    private var plannedToday: PlannedDay? {
        let today = MetricService.day(Date())
        return store.data.plannedDay(on: today).flatMap { $0.exercises.isEmpty || store.data.trained(on: today) ? nil : $0 }
    }

    private var name: String { language.text("Amoor", "Ամուր") }

    private func activeWorkout(_ session: WorkoutSession) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(language.text("Workout in progress", "Ընթացիկ մարզում")).font(.largeTitle.bold())
            Text(language.sets(session.loggedSets) + language.text(" logged", " գրանցված է"))
                .foregroundStyle(Color.secondaryText).rollingNumber(Double(session.loggedSets))
            ProgressView(value: Double(session.loggedSets), total: Double(max(1, session.totalSets))).tint(.mint)
                .accessibilityLabel(language.text("Workout progress", "Մարզման առաջընթաց"))
            Button(action: start) {
                WideButtonLabel(title: language.text("Resume workout", "Շարունակել մարզումը"), systemImage: "play.fill")
            }.buttonStyle(.glassProminent).tint(.prominentFill).accessibilityIdentifier("start-workout")
        }
    }

    private struct GoalState: Equatable { let week: String?; let isCovered: Bool }

    /// Identifies this program week once its workout goal is reached.
    private var reachedWeek: String? {
        guard let program = dashboard?.program, program.target > 0, program.completed >= program.target else { return nil }
        let start = program.milestones.first { $0.kind == "start" }?.date ?? ""
        return "\(start)#\(program.week)"
    }

    private func celebrateGoal() {
        guard let week = reachedWeek, !isCovered, week != celebratedWeek else { return }
        celebratedWeek = week
        celebrations += 1
    }

    private func refresh() async {
        let snapshot = store.data
        do {
            let result = try await inBackground { try SharedTrainingDashboard().dashboard(data: snapshot) }
            guard !Task.isCancelled, snapshot == store.data else { return }
            dashboard = result; error = nil
        } catch { if !Task.isCancelled { self.error = error.userMessage } }
    }

    private func refreshLoop() async {
        while !Task.isCancelled {
            await refresh()
            let delay = dashboard.map { max(1, min(3600, $0.nextChange / 1000 - Date().timeIntervalSince1970 + 1)) } ?? 60
            do { try await Task.sleep(for: .seconds(delay)) } catch { return }
        }
    }

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14, content: content)
            .card()
    }

    private func linkLabel(_ title: String, detail: String? = nil) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if let detail { Text(detail).font(.caption).foregroundStyle(Color.secondaryText) }
            }
            Spacer()
            DisclosureChevron()
        }.contentShape(Rectangle())
    }

    private func programCard(_ program: TrainingDashboard.Program) -> some View {
        card {
            Text(language.text("This training week", "Այս մարզման շաբաթը")).font(.headline)
            AdaptiveRow {
                ProgressRing(progress: Double(program.completed) / Double(max(1, program.target))) {
                    let reached = reachedWeek != nil
                    VStack(spacing: 0) {
                        if reached { Image(systemName: "checkmark").font(.title2.bold()).foregroundStyle(Color.brand).transition(.opacity) }
                        Text("\(program.completed)/\(program.target)").font(reached ? .caption.bold() : .title2.bold()).rollingNumber(Double(program.completed))
                    }.motion(Motion.enter, value: reached)
                }.frame(width: 78, height: 78).celebratesGoal(trigger: celebrations).accessibilityLabel(language.text("Weekly workouts", "Շաբաթական մարզումներ") + " \(program.completed)/\(program.target)")
                VStack(alignment: .leading, spacing: 6) {
                    Text(language.text("Workout goal", "Մարզման նպատակ")).font(.headline)
                    Text(language.text("\(program.streak)-week streak", "\(program.streak) շաբաթ անընդմեջ")).foregroundStyle(Color.secondaryText)
                    if program.deload { Label(language.text("Deload week", "Թեթևացման շաբաթ"), systemImage: "leaf.fill").foregroundStyle(Color.caution) }
                }.font(.subheadline)
            }
            if program.week >= 1 { deloadButton(program) }
            if let date = dashboard?.lastWorkout { Text(language.text("Last workout", "Վերջին մարզումը") + " · " + language.day(date)).font(.caption).foregroundStyle(Color.secondaryText) }
        }
    }

    /// Weeks the program already schedules as deloads cannot be switched off here.
    @ViewBuilder
    private func deloadButton(_ program: TrainingDashboard.Program) -> some View {
        let isManual = store.data.isManualDeload(week: program.week)
        if isManual || !program.deload {
            Button(isManual ? language.text("Cancel deload week", "Չեղարկել թեթևացման շաբաթը") : language.text("Make this a deload week", "Դարձնել թեթևացման շաբաթ"),
                   systemImage: isManual ? "arrow.uturn.backward" : "leaf") {
                store.updateData { try $0.setManualDeload(!isManual, week: program.week) }
            }.buttonStyle(.glass).accessibilityIdentifier("deload-week")
        }
    }

    private func coverageCard(_ value: TrainingDashboard) -> some View {
        card {
            Text(language.text("Muscle coverage", "Մկանների ընդգրկում")).font(.headline)
            Text(language.day(value.days.first ?? value.start) + " – " + language.day(value.end)).font(.caption).foregroundStyle(Color.secondaryText)
            MuscleExplorer(store: store, values: value.credits, workouts: store.workouts(on: value.days),
                           style: .coverage(value), language: language, destination: $destination)
            Button { showingFrequency = true } label: {
                linkLabel(language.text("Training frequency", "Մարզման հաճախականություն"), detail: language.text("7-day chart by muscle", "7 օրվա գծապատկեր ըստ մկանի"))
            }.buttonStyle(.plain).accessibilityIdentifier("training-frequency")
            if !value.unmapped.isEmpty {
                Button { destination = .unclassified } label: {
                    HStack {
                        Text(language.text("Exercises without muscles", "Վարժություններ առանց մկանների") + ": \(value.unmapped.count)")
                        Spacer()
                        DisclosureChevron()
                    }.font(.subheadline).frame(minHeight: 44).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityIdentifier("unclassified-exercises")
            }
        }
    }

    private func weightCard(_ value: TrainingDashboard) -> some View {
        card {
            AdaptiveRow {
                Text(language.text("Body weight", "Մարմնի քաշ")).font(.headline)
                Spacer()
                Button(language.text("Log weight", "Գրանցել քաշը"), systemImage: "plus") {
                    let day = MetricService.day(Date())
                    weightEditor = store.data.records("weights")[day].map { MeasurementSelection(id: day, record: $0) } ?? MeasurementSelection(id: "", record: .object([:]))
                }.buttonStyle(.glass)
            }
            AdaptiveRow {
                VStack(alignment: .leading) {
                    Text(value.weightAverage.map { language.kilograms($0, digits: 1) } ?? "—").font(.title2.bold()).rollingNumber(value.weightAverage ?? 0)
                    Text(language.text("14-day average", "14-օրյա միջին")).font(.caption).foregroundStyle(Color.secondaryText)
                }
                Spacer()
                if let change = value.program?.weightChange {
                    VStack(alignment: .leading) {
                        Text(language.kilograms(change, digits: 1, signed: true)).font(.title2.bold())
                        Text(language.text("Weekly change", "Շաբաթական փոփոխություն")).font(.caption).foregroundStyle(Color.secondaryText)
                    }
                }
            }
            NavigationLink { MeasurementsView(store: store, kind: .weights, language: language) } label: { linkLabel(language.text("Weigh-in history", "Կշռումների պատմություն")) }
        }
    }

    private func timelineCard(_ program: TrainingDashboard.Program) -> some View {
        card {
            Text(language.text("Training program", "Մարզման ծրագիր")).font(.headline)
            Text(language.text("Week", "Շաբաթ") + " \(program.week)" + (program.totalWeeks.map { "/\($0)" } ?? "")).font(.title2.bold())
            let total = min(52, max(6, program.totalWeeks ?? max(6, program.week + 5)))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 12), spacing: 4) {
                ForEach(1...total, id: \.self) { week in
                    RoundedRectangle(cornerRadius: 3).fill(week == program.week ? Color.mint : program.deloadWeeks.contains(week) ? .orange.opacity(0.7) : week < program.week ? .secondary.opacity(0.6) : .secondary.opacity(0.15))
                        .frame(height: 12).motion(Motion.value, value: program.deloadWeeks).accessibilityLabel(language.text("Week", "Շաբաթ") + " \(week)")
                }
            }
            ForEach(program.milestones) { milestone in
                HStack {
                    VStack(alignment: .leading) {
                        Text(milestoneName(milestone))
                        Text(language.day(milestone.date)).font(.caption).foregroundStyle(Color.secondaryText)
                    }
                    Spacer()
                    Text(milestone.days > 0 ? language.text(milestone.days == 1 ? "in 1 day" : "in \(milestone.days) days", "\(milestone.days) օրից") : language.text("today", "այսօր")).monospacedDigit().foregroundStyle(Color.secondaryText)
                }.font(.subheadline)
            }
        }
    }

    private func milestoneName(_ value: TrainingDashboard.Program.Milestone) -> String {
        switch value.kind {
        case "start": language.text("Program start", "Ծրագրի սկիզբ")
        case "deload": language.text("Deload week", "Թեթևացման շաբաթ") + " \(value.week ?? 0)"
        case "inbody": "InBody"
        default: language.text("Program ends", "Ծրագրի ավարտ")
        }
    }

    private func metric(_ value: Int, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(value, format: .number).font(.system(.largeTitle, design: .rounded).bold()).rollingNumber(Double(value))
            Text(label).font(.subheadline).foregroundStyle(Color.secondaryText)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
