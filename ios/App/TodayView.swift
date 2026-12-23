import SwiftUI
import TrainingCore

@MainActor
struct TodayView: View {
    @ObservedObject var store: WorkoutStore
    let language: TrainingLanguage
    let start: () -> Void
    @State private var dashboard: TrainingDashboard?
    @State private var error: String?
    @State private var weightEditor: MeasurementSelection?
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let summary = WorkoutSummary(sessions: store.workouts)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    Label(language.text("Your training", "Քո մարզումները"), systemImage: "figure.strengthtraining.traditional")
                        .font(.headline).foregroundStyle(Color.secondaryText)
                    Text(store.active == nil ? language.text("Ready to train?", "Պատրա՞ստ ես մարզվել") : language.text("Workout in progress", "Ընթացիկ մարզում"))
                        .font(.largeTitle.bold())
                    if let active = store.active {
                        Text("\(active.loggedSets) " + language.text("sets logged", "գրանցված մոտեցում"))
                            .foregroundStyle(Color.secondaryText).rollingNumber(Double(active.loggedSets))
                        ProgressView(value: Double(active.loggedSets), total: Double(max(1, active.totalSets))).tint(.mint)
                            .accessibilityLabel(language.text("Workout progress", "Մարզման առաջընթաց"))
                    }
                    Button(action: start) {
                        Label(store.active == nil ? language.text("Start workout", "Սկսել մարզումը") : language.text("Resume workout", "Շարունակել մարզումը"), systemImage: "play.fill")
                            .frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(.prominentFill)
                    .accessibilityIdentifier("start-workout")
                    if store.active == nil {
                        NavigationLink {
                            PlanningView(store: store, language: language, started: start)
                        } label: {
                            Label(language.text("Suggest a workout", "Առաջարկել մարզում"), systemImage: "sparkles")
                                .frame(maxWidth: .infinity).padding(.vertical, 8)
                        }.buttonStyle(.glass).accessibilityIdentifier("suggest-workout")
                    }
                }
                .card(highlighted: true)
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
                    if let program = dashboard.program { timelineCard(program) }
                } else if let error { Text(error).foregroundStyle(Color.secondaryText) }
                else { ProgressView().frame(maxWidth: .infinity) }
            }
            .padding(16)
            .motion(Motion.enter, value: dashboard == nil)
        }
        .background(Color.screen)
        .navigationTitle(language.text("Training Log", "Մարզման օրագիր"))
        .task(id: store.data) { await refreshLoop() }
        .onChange(of: scenePhase) { if scenePhase == .active { Task { await refresh() } } }
        .sheet(item: $weightEditor) { selection in MeasurementEditor(store: store, kind: .weights, selection: selection, language: language) }
    }

    private func refresh() async {
        let snapshot = store.data
        do {
            let result = try await Task.detached { try SharedTrainingDashboard().dashboard(data: snapshot) }.value
            guard !Task.isCancelled, snapshot == store.data else { return }
            dashboard = result; error = nil
        } catch { if !Task.isCancelled { self.error = error.localizedDescription } }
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

    private func linkLabel(_ title: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(Color.secondaryText).accessibilityHidden(true)
        }.contentShape(Rectangle())
    }

    private func programCard(_ program: TrainingDashboard.Program) -> some View {
        card {
            Text(language.text("This training week", "Այս մարզման շաբաթը")).font(.headline)
            AdaptiveRow {
                ProgressRing(progress: Double(program.completed) / Double(max(1, program.target))) {
                    Text("\(program.completed)/\(program.target)").font(.title2.bold()).rollingNumber(Double(program.completed))
                }.frame(width: 78, height: 78).accessibilityLabel(language.text("Weekly workouts", "Շաբաթական մարզումներ") + " \(program.completed)/\(program.target)")
                VStack(alignment: .leading, spacing: 6) {
                    Text(language.text("Workout goal", "Մարզման նպատակ")).font(.headline)
                    Text(language.text("Streak", "Հաջորդական շաբաթներ") + " · \(program.streak)").foregroundStyle(Color.secondaryText)
                    if program.deload { Label(language.text("Deload week", "Թեթևացման շաբաթ"), systemImage: "leaf.fill").foregroundStyle(Color.caution) }
                }.font(.subheadline)
            }
            if program.week >= 1 { deloadButton(program) }
            if let date = dashboard?.lastWorkout { Text(language.text("Last workout", "Վերջին մարզումը") + " · " + date).font(.caption).foregroundStyle(Color.secondaryText) }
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
            Text(value.start + " – " + value.end).font(.caption).foregroundStyle(Color.secondaryText)
            MuscleMapView(values: value.credits, target: 2, language: language)
            DisclosureGroup(language.text("Training frequency", "Մարզման հաճախականություն")) {
                ForEach(MuscleNames.entries.sorted { value.credits[$0.0, default: 0] < value.credits[$1.0, default: 0] }, id: \.0) { row in
                    HStack {
                        Text(language.text(row.1, row.2)).font(.subheadline)
                        Spacer()
                        Text(value.credits[row.0, default: 0].formatted() + "/2").monospacedDigit().foregroundStyle(value.credits[row.0, default: 0] >= 2 ? Color.brand : .secondaryText)
                    }.padding(.vertical, 3)
                }
            }
            if !value.unmapped.isEmpty { Text(language.text("Unclassified exercises", "Չդասակարգված վարժություններ") + ": \(value.unmapped.count)").font(.caption).foregroundStyle(Color.secondaryText) }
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
                    Text(value.weightAverage.map { $0.formatted(.number.precision(.fractionLength(1))) + " kg" } ?? "—").font(.title2.bold()).rollingNumber(value.weightAverage ?? 0)
                    Text(language.text("14-day average", "14-օրյա միջին")).font(.caption).foregroundStyle(Color.secondaryText)
                }
                Spacer()
                if let change = value.program?.weightChange {
                    VStack(alignment: .leading) {
                        Text(change.formatted(.number.sign(strategy: .always()).precision(.fractionLength(1))) + " kg").font(.title2.bold())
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
                        Text(milestone.date).font(.caption).foregroundStyle(Color.secondaryText)
                    }
                    Spacer()
                    Text(language.text("Days", "Օր") + " · \(milestone.days)").monospacedDigit().foregroundStyle(Color.secondaryText)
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
