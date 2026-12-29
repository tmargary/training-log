import SwiftUI
import TrainingCore

/// The coming two weeks, one workout a day. Apart from today's suggestion: nothing here starts by itself.
@MainActor
struct PlanAheadView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    let started: () -> Void
    @State private var opened: String?
    @State private var isClearing = false
    @State private var builder = PlanAheadBuilder()

    var body: some View {
        let today = MetricService.day(Date()), planned = Dictionary(uniqueKeysWithValues: store.data.plannedDays.map { ($0.day, $0) })
        let missed = store.data.missedDays(), days = Self.days(from: Date()), free = store.data.nextFreeDay()
        List {
            week
            if !missed.isEmpty {
                Section(language.text("Missed", "Բաց թողնված")) {
                    ForEach(missed) { day in
                        AdaptiveRow {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(title(day)).font(.body.weight(.semibold))
                                Text(language.day(day.day)).font(.subheadline).foregroundStyle(Color.secondaryText)
                            }.frame(maxWidth: .infinity, alignment: .leading)
                            if let free {
                                Button(doIt(on: free)) { store.updateData { try $0.movePlannedDay(day.day, to: free) } }
                                    .buttonStyle(.bordered).accessibilityIdentifier("do-missed-workout")
                            }
                        }
                        .rowActions(language, delete: { store.updateData { $0.removePlannedDay(day.day) } })
                    }
                }
            }
            section(language.text("Next 7 days", "Առաջիկա 7 օրը"), Array(days.prefix(7)), planned)
            section(language.text("The week after", "Հաջորդ շաբաթը"), Array(days.dropFirst(7)), planned)
            if planned.keys.contains(where: { $0 >= today }) {
                Section {
                    Button(language.text("Clear the plan", "Մաքրել պլանը"), role: .destructive) { isClearing = true }
                        .confirmationDialog(language.text("Remove every planned workout?", "Հեռացնե՞լ բոլոր պլանավորված մարզումները"), isPresented: $isClearing, titleVisibility: .visible) {
                            Button(language.text("Remove all", "Հեռացնել բոլորը"), role: .destructive) {
                                store.updateData { data in for day in data.plannedDays { data.removePlannedDay(day.day) } }
                            }
                        }
                }
            }
        }
        .motion(Motion.enter, value: store.data.plannedDays)
        .navigationTitle(language.text("Plan ahead", "Առաջիկա օրերը")).navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $opened) { PlannedDayView(store: store, day: $0, language: language, started: started) }
    }

    /// Builds the days that the week still needs.
    private var week: some View {
        let open = WeekPlanner().openDays(store.data)
        return Section {
            WorkoutBuilder(store: store, creator: $builder.creator, state: builder.state, language: language,
                           createTitle: language.text("Plan my week", "Պլանավորել շաբաթս"), ask: .days(open), canCreate: !open.isEmpty,
                           create: { Task { await builder.fillWeek(in: store) } }, receive: { builder.receiveWeek($0, in: store) })
                .listRowSeparator(.hidden)
            if builder.creator == .algorithm {
                Button { Task { await builder.fillWeek(in: store) } } label: {
                    if builder.state.isAsking { ProgressView().frame(maxWidth: .infinity, minHeight: 44) }
                    else { WideButtonLabel(title: language.text("Plan my week", "Պլանավորել շաբաթս"), systemImage: "wand.and.stars") }
                }
                .buttonStyle(.borderedProminent).tint(.prominentFill).disabled(builder.state.isAsking || open.isEmpty).accessibilityIdentifier("plan-week")
            }
        } header: { Text(language.text("Build it with", "Ինչով կազմել")) } footer: {
            VStack(alignment: .leading, spacing: 4) {
                Text(explanation)
                if open.isEmpty { Text(language.text("These 7 days are already planned. Remove a day to plan it again.", "Այս 7 օրն արդեն պլանավորված է։ Հեռացրու օրը՝ նորից պլանավորելու համար։")) }
                else if let progress = builder.progress { Text(language.text("Day \(progress.day) of \(progress.count)", "Օր \(progress.day)/\(progress.count)")).monospacedDigit() }
                if let error = builder.error { Text(error).foregroundStyle(.red) }
            }
        }
    }

    private static func days(from now: Date) -> [Date] { (0..<14).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: now) } }

    private var explanation: String {
        let days = min(6, max(1, store.data.trainingPreferences.days))
        let split = days > 3 ? language.text("upper and lower body in turn", "վերին և ստորին մարմինը հերթով") : language.text("the whole body each time", "ամեն անգամ ամբողջ մարմինը")
        return language.workouts(days) + ", " + split + language.text(". Days you planned yourself stay. Weights are chosen on the day.", "։ Քո պլանավորած օրերը մնում են։ Քաշերն ընտրվում են տվյալ օրը։")
    }

    private func section(_ name: String, _ days: [Date], _ planned: [String: PlannedDay]) -> some View {
        Section(name) {
            ForEach(days, id: \.self) { date in
                let day = MetricService.day(date)
                if let planned = planned[day] {
                    Button { opened = day } label: { row(date, planned) }
                        .foregroundStyle(Color.primary).accessibilityIdentifier("planned-day")
                        .rowActions(language, delete: { store.updateData { $0.removePlannedDay(day) } })
                } else {
                    Button { add(day) } label: {
                        HStack(spacing: 14) {
                            dateLabel(date)
                            Text(language.text("Rest", "Հանգիստ")).foregroundStyle(Color.secondaryText)
                            Spacer()
                            Image(systemName: "plus").font(.footnote.bold()).foregroundStyle(Color.brand).accessibilityHidden(true)
                        }.frame(minHeight: 44).contentShape(Rectangle())
                    }
                    .foregroundStyle(Color.primary).accessibilityIdentifier("open-day")
                    .accessibilityHint(language.text("Plans a workout", "Պլանավորում է մարզում"))
                }
            }
        }
    }

    private func row(_ date: Date, _ planned: PlannedDay) -> some View {
        HStack(spacing: 14) {
            dateLabel(date)
            VStack(alignment: .leading, spacing: 2) {
                Text(title(planned)).font(.body.weight(.semibold))
                PlanFacts(plan: planned.plan, language: language)
            }.multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            if store.data.isDone(planned) {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.success).accessibilityLabel(language.text("Done", "Արված է"))
            } else { DisclosureChevron() }
        }.frame(minHeight: 44).contentShape(Rectangle())
    }

    private func dateLabel(_ date: Date) -> some View {
        VStack(spacing: 0) {
            Text(date, format: .dateTime.weekday(.abbreviated)).font(.caption).foregroundStyle(Color.secondaryText)
            Text(date, format: .dateTime.day()).font(.title3.bold()).monospacedDigit()
                .foregroundStyle(Calendar.current.isDateInToday(date) ? Color.brand : .primary)
        }.frame(minWidth: 40).accessibilityElement(children: .combine)
    }

    /// Names the day a missed workout would move to.
    private func doIt(on day: String) -> String {
        guard let date = MetricService.date(day) else { return language.day(day) }
        if Calendar.current.isDateInToday(date) { return language.text("Do it today", "Անել այսօր") }
        if Calendar.current.isDateInTomorrow(date) { return language.text("Do it tomorrow", "Անել վաղը") }
        return language.text("Do it on \(language.day(day))", "Տեղափոխել՝ \(language.day(day))")
    }

    private func title(_ planned: PlannedDay) -> String { store.title(of: planned, language) }

    /// A whole-body workout of the usual length to begin with.
    private func add(_ day: String) {
        let usual = PlannedDay(day: day, minutes: store.data.trainingPreferences.minutes)
        Task {
            if await store.suggestExercises(for: usual) { opened = day }
        }
    }
}

/// One planned workout: its day, muscles, time and exercises. Every change is stored at once.
@MainActor
struct PlannedDayView: View {
    let store: WorkoutStore
    @State var day: String
    let language: TrainingLanguage
    let started: () -> Void
    @State private var isSuggesting = false
    @State private var isPicking = false
    @State private var destination: TrainingDestination?
    @State private var builder = PlanAheadBuilder()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            if let planned = store.data.plannedDay(on: day) {
                // A section of its own: beside a row with a background, the button would run into it.
                if day == MetricService.day(Date()), store.active == nil, !planned.exercises.isEmpty {
                    Section {
                        StartPlannedButton(store: store, planned: planned, language: language) { dismiss(); started() }
                            .buttonStyle(.borderedProminent).tint(.prominentFill)
                            .listRowInsets(EdgeInsets()).listRowBackground(Color.clear)
                    }
                }
                Section {
                    DatePicker(language.text("Day", "Օր"), selection: date, in: Calendar.current.startOfDay(for: Date())..., displayedComponents: .date)
                }
                Section {
                    WorkoutChoices(minutes: minutes(planned), focus: focus(planned), language: language)
                } footer: { Text(language.text("Another choice here picks new exercises.", "Այստեղ այլ ընտրությունը բերում է նոր վարժություններ։")) }
                Section(language.text("Build it with", "Ինչով կազմել")) {
                    WorkoutBuilder(store: store, creator: $builder.creator, state: builder.state, language: language,
                                   createTitle: language.text("Create workout", "Կազմել մարզումը"), ask: .days([planned]),
                                   create: { Task { await builder.build(planned, in: store) } }, receive: { builder.receive($0, for: planned, in: store) })
                        .listRowSeparator(.hidden)
                }
                exercises(planned)
                Section {
                    Button(language.text("Remove this workout", "Հեռացնել այս մարզումը"), role: .destructive) {
                        if store.updateData({ $0.removePlannedDay(day) }) { dismiss() }
                    }.accessibilityIdentifier("remove-planned-day")
                }
            }
        }
        .navigationTitle(MetricService.date(day).map { $0.formatted(Date.FormatStyle(locale: language.locale).weekday(.wide).day().month(.abbreviated)) } ?? day)
        .navigationBarTitleDisplayMode(.inline)
        .opensTraining($destination, store: store, language: language)
        .sheet(isPresented: $isPicking) {
            ExercisePickerSheet(store: store, language: language) { exercise in
                isPicking = false
                change { $0.exercises.add(exercise) }
            }
        }
    }

    private func exercises(_ planned: PlannedDay) -> some View {
        PlannedExercisesSection(store: store, exercises: Binding(get: { planned.exercises }, set: { new in change { $0.exercises = new } }),
                                destination: $destination, isPicking: $isPicking, isBusy: isSuggesting || builder.state.isAsking,
                                footer: language.text("Hold and drag to reorder, swipe to remove. Weights are chosen on the day, from what you lift until then.",
                                                      "Պահիր և քաշիր՝ դասավորելու, սահեցրու՝ հեռացնելու համար։ Քաշերն ընտրվում են տվյալ օրը՝ ըստ մինչ այդ արված մարզումների։"),
                                language: language, suggest: builder.creator == .algorithm ? { suggest(planned) } : nil)
    }

    private var date: Binding<Date> {
        Binding(get: { MetricService.date(day) ?? Date() }, set: { new in
            let other = MetricService.day(new)
            if store.updateData({ try $0.movePlannedDay(day, to: other) }) { day = other }
        })
    }

    // The exercises depend on these two.
    private func minutes(_ planned: PlannedDay) -> Binding<Int> {
        Binding(get: { planned.minutes }, set: { new in if new != planned.minutes { choose { $0.minutes = new } } })
    }

    private func focus(_ planned: PlannedDay) -> Binding<WorkoutFocus> {
        let usual = store.data.trainingPreferences.minutes
        return Binding(get: { planned.focus }, set: { new in if new != planned.focus { choose { $0.setFocus(new, usualMinutes: usual) } } })
    }

    private func choose(_ mutation: (inout PlannedDay) -> Void) {
        change(mutation)
        builder.forgetAnswer()
        if let changed = store.data.plannedDay(on: day) { suggest(changed) }
    }

    private func change(_ mutation: (inout PlannedDay) -> Void) {
        store.updateData { data in
            guard var planned = data.plannedDay(on: day) else { return }
            mutation(&planned)
            try data.setPlannedDay(planned)
        }
    }

    private func suggest(_ planned: PlannedDay) {
        isSuggesting = true
        Task {
            _ = await store.suggestExercises(for: planned)
            isSuggesting = false
        }
    }
}

/// What was planned for today, below the usual ways to start.
struct PlannedTodayCard: View {
    let store: WorkoutStore
    let planned: PlannedDay
    let language: TrainingLanguage
    let started: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            NavigationLink { PlannedDayView(store: store, day: planned.day, language: language, started: started) } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Label(language.text("Planned for today", "Այսօրվա պլանը"), systemImage: "calendar").font(.subheadline.weight(.semibold)).foregroundStyle(Color.secondaryText)
                        Text(store.title(of: planned, language)).font(.title3.bold())
                        PlanFacts(plan: planned.plan, language: language)
                    }.multilineTextAlignment(.leading)
                    Spacer()
                    DisclosureChevron()
                }.contentShape(Rectangle())
            }.buttonStyle(.plain).accessibilityIdentifier("planned-today")
            StartPlannedButton(store: store, planned: planned, language: language, started: started).buttonStyle(.bordered)
        }.card()
    }
}

/// Its style comes from outside: the main button of the day's page, a quieter one on Today.
private struct StartPlannedButton: View {
    let store: WorkoutStore
    let planned: PlannedDay
    let language: TrainingLanguage
    let started: () -> Void
    @State private var isStarting = false

    var body: some View {
        Button {
            isStarting = true
            Task {
                let isOpen = await store.start(planned)
                isStarting = false
                if isOpen { started() }
            }
        } label: { WideButtonLabel(title: language.text("Start planned workout", "Սկսել պլանավորվածը"), systemImage: "play.fill") }
            .disabled(isStarting).accessibilityIdentifier("start-planned-workout")
    }
}

extension WorkoutStore {
    /// The chosen halves by name, or else the chosen groups.
    func title(of planned: PlannedDay, _ language: TrainingLanguage) -> String { title(for: planned.focus, language) }

    func title(for focus: WorkoutFocus, _ language: TrainingLanguage) -> String {
        if focus.isStretching {
            let name = language.text("Stretching", "Ձգումներ")
            return focus.groups.isEmpty ? name : name + " · " + title(for: WorkoutFocus(groups: focus.groups), language)
        }
        return switch focus.groups {
        case TrainingPreferences.Priority.upperBody: language.text("Upper body", "Վերին մարմին")
        case TrainingPreferences.Priority.lowerBody: language.text("Lower body", "Ստորին մարմին")
        case []: language.text("Full body", "Ամբողջ մարմին")
        default: focus.groups.map { $0.title(language) }.joined(separator: ", ")
        }
    }

    /// Stores the day with the planner's exercises for its muscles and time.
    func suggestExercises(for planned: PlannedDay) async -> Bool {
        let exercises = definitions
        do { return try await fill(planned) { data in try await inBackground { try WeekPlanner().suggest(for: planned, data: data, exercises: exercises) } } }
        catch { errorMessage = error.userMessage; return false }
    }

    /// Stores the day with the exercises that are found for it, unless its choices changed meanwhile.
    func fill(_ planned: PlannedDay, find: @Sendable (TrainingData) async throws -> [PlannedDay.Exercise]) async throws -> Bool {
        let data = self.data, before = data.plannedDay(on: planned.day)
        let found = try await find(data)
        let current = self.data.plannedDay(on: planned.day)
        guard current?.focus == before?.focus, current?.minutes == before?.minutes, (current == nil) == (before == nil) else { return false }
        var filled = planned
        filled.exercises = found
        return updateData { try $0.setPlannedDay(filled) }
    }
}
