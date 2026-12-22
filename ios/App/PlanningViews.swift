import SwiftUI
import TrainingCore

enum MuscleNames {
    static let entries: [(String, String, String)] = [
        ("chest", "Chest", "Կուրծք"), ("shoulders", "Shoulders", "Ուսեր"), ("upperTraps", "Upper traps", "Վերին սեղանաձև մկաններ"),
        ("upperBack", "Upper back", "Մեջքի վերին հատված"), ("lats", "Lats", "Լայնագույն մկաններ"), ("biceps", "Biceps", "Բիցեպս"),
        ("triceps", "Triceps", "Տրիցեպս"), ("forearms", "Forearms", "Նախաբազուկներ"), ("core", "Core", "Կորիզ"),
        ("lowerBack", "Lower back", "Գոտկատեղ"), ("glutes", "Glutes", "Հետույք"), ("quads", "Quads", "Քառագլուխ"),
        ("hamstrings", "Hamstrings", "Ազդրի հետև"), ("adductors", "Adductors", "Առբերիչ մկաններ"), ("calves", "Calves", "Սրունք")
    ]
    static func name(_ id: String, _ language: TrainingLanguage) -> String {
        guard let row = entries.first(where: { $0.0 == id }) else { return id }
        return language.text(row.1, row.2)
    }
}

@MainActor
final class PlanningViewModel: ObservableObject {
    @Published private(set) var plan: WorkoutPlan?
    @Published private(set) var error: String?
    private let planner: any WorkoutPlanning
    init(planner: any WorkoutPlanning = SharedWorkoutPlanner()) { self.planner = planner }
    func refresh(data: TrainingData, minutes: Int, energy: String, sore: Set<String>) {
        do {
            plan = try planner.plan(data: data, checkIn: WorkoutCheckIn(minutes: minutes, energy: energy, sore: sore.sorted()), now: Date())
            error = nil
        } catch { plan = nil; self.error = error.localizedDescription }
    }
}

@MainActor
struct PlanningView: View {
    @ObservedObject var store: WorkoutStore
    let language: TrainingLanguage
    let started: () -> Void
    @StateObject private var model = PlanningViewModel()
    @State private var minutes = 60
    @State private var energy = "normal"
    @State private var sore = Set<String>()
    @State private var lastData: TrainingData?
    @Environment(\.scenePhase) private var scenePhase
    var body: some View {
        Form {
            Section(language.text("Before you train", "Մարզումից առաջ")) {
                Stepper(language.text("Available time", "Հասանելի ժամանակ") + ": \(minutes) min", value: $minutes, in: 10...180, step: 5)
                Picker(language.text("Energy", "Էներգիա"), selection: $energy) {
                    Text(language.text("Low", "Ցածր")).tag("low")
                    Text(language.text("Normal", "Սովորական")).tag("normal")
                    Text(language.text("High", "Բարձր")).tag("high")
                }
                DisclosureGroup(language.text("Sore muscles", "Ցավոտ մկաններ")) {
                    ForEach(MuscleNames.entries, id: \.0) { row in
                        Toggle(language.text(row.1, row.2), isOn: Binding(get: { sore.contains(row.0) }, set: { if $0 { sore.insert(row.0) } else { sore.remove(row.0) } }))
                    }
                }
                NavigationLink(language.text("Training preferences", "Մարզման նախընտրություններ")) { TrainingPreferencesView(store: store, language: language) }
            }
            if let plan = model.plan {
                Section(language.text("Suggested workout", "Առաջարկվող մարզում") + " · \(plan.minutes) min") {
                    if plan.items.isEmpty { Text(language.text("No suitable exercises for this check-in. Adjust the time or your preferences.", "Այս պայմանների համար համապատասխան վարժություններ չկան։ Փոխիր ժամանակը կամ նախընտրությունները։")) }
                    ForEach(plan.items) { item in
                        VStack(alignment: .leading, spacing: 5) {
                            Text(store.catalog.first(where: { $0.id == item.id })?.name(language) ?? item.id).font(.headline)
                            Text("\(item.sets) × \(item.low.formatted())–\(item.high.formatted()) · " + (store.catalog.first(where: { $0.id == item.id })?.unit.label(language) ?? ""))
                            if let load = item.load { Text(language.text("Suggested weight", "Առաջարկվող քաշ") + ": \(load.formatted()) kg").font(.caption) }
                            Text(language.text("Rest", "Հանգիստ") + ": \(item.rest) s" + (item.rir.map { " · RIR \($0)" } ?? "")).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Button(language.text("Start suggested workout", "Սկսել առաջարկվող մարզումը")) {
                        guard lastData == store.data else { refresh(); return }
                        // Recompute at the point of use: recovery windows may have expired while previewing.
                        refresh()
                        if let fresh = model.plan, store.start(fresh) { started() }
                    }.disabled(plan.items.isEmpty || store.active != nil).accessibilityIdentifier("start-suggested-workout")
                }
                Section(language.text("Muscle coverage · past 7 days", "Մկանների ընդգրկում · վերջին 7 օրը")) {
                    ForEach(MuscleNames.entries, id: \.0) { row in
                        HStack {
                            Text(language.text(row.1, row.2))
                            Spacer()
                            Text((plan.credits[row.0] ?? 0).formatted() + " / 2")
                                .foregroundStyle((plan.credits[row.0] ?? 0) >= 2 ? .green : .secondary)
                        }
                    }
                    Text(language.text("Primary work earns 1 exposure per workout; assisting work earns 0.5. Warm-ups are excluded.", "Հիմնական աշխատանքը մեկ մարզման համար տալիս է 1 միավոր, օժանդակ աշխատանքը՝ 0.5։ Տաքացման մոտեցումները չեն հաշվվում։")).font(.caption)
                }
                if !plan.deferred.isEmpty {
                    Section(language.text("Not covered in this plan", "Այս պլանում չընդգրկված")) {
                        ForEach(plan.deferred, id: \.id) { item in
                            LabeledContent(MuscleNames.name(item.id, language), value: reason(item.reason))
                        }
                    }
                }
                if !plan.unmapped.isEmpty { Section { Text(language.text("Unclassified exercises", "Չդասակարգված վարժություններ") + ": " + plan.unmapped.joined(separator: ", ")) } }
            }
            if let error = model.error { Section { Text(error).foregroundStyle(.red) } }
        }
        .navigationTitle(language.text("Plan workout", "Պլանավորել մարզումը"))
        .onAppear(perform: refresh)
        .onChange(of: minutes) { refresh() }.onChange(of: energy) { refresh() }.onChange(of: sore) { refresh() }
        .onChange(of: store.data) { refresh() }
        .onChange(of: scenePhase) { if scenePhase == .active { refresh() } }
    }
    private func refresh() { model.refresh(data: store.data, minutes: minutes, energy: energy, sore: sore); lastData = store.data }
    private func reason(_ key: String) -> String {
        switch key {
        case "sore": language.text("Soreness", "Ցավոտություն")
        case "recent": language.text("Recently trained", "Վերջերս մարզված")
        case "equipment": language.text("Equipment", "Սարքավորումներ")
        case "recovery": language.text("Recovery", "Վերականգնում")
        default: language.text("Available time", "Հասանելի ժամանակ")
        }
    }
}

@MainActor
struct TrainingPreferencesView: View {
    @ObservedObject var store: WorkoutStore
    let language: TrainingLanguage
    @State private var equipment = "gym"
    @State private var days = "3"
    @State private var priorities = ""
    @State private var excluded = ""
    @State private var start = Date()
    @State private var saved = false
    var body: some View {
        Form {
            Section { NavigationLink(language.text("Full profile", "Ամբողջական պրոֆիլ")) { ProfileQuestionnaireView(store: store, language: language) } }
            Section(language.text("Available equipment", "Հասանելի սարքավորումներ")) {
                TextField(language.text("e.g. gym, dumbbells only, bodyweight only", "օր․ gym, dumbbells only, bodyweight only"), text: $equipment)
            }
            Picker(language.text("Training days per week", "Շաբաթական մարզման օրեր"), selection: $days) { ForEach(2...4, id: \.self) { Text("\($0)").tag(String($0)) } }
            DatePicker(language.text("Program start", "Ծրագրի սկիզբ"), selection: $start, displayedComponents: .date)
            TextField(language.text("Priority muscles", "Առաջնահերթ մկաններ"), text: $priorities)
            TextField(language.text("Exercises to exclude · full names", "Բացառվող վարժություններ · ամբողջական անուններ"), text: $excluded, axis: .vertical)
            Button(language.text("Save preferences", "Պահպանել նախընտրությունները")) {
                var settings = store.data.records("settings")
                var profile = settings["nativeProfile"]?.object ?? [:]
                profile["equipment"] = .string(equipment); profile["days"] = .string(days)
                profile["priorities"] = .string(priorities); profile["disliked"] = .string(excluded)
                profile["start"] = .string(MetricService.day(start))
                settings["nativeProfile"] = .object(profile)
                saved = store.updateData { $0.collections["settings"] = .object(settings) }
            }
            if saved { Text(language.text("Saved", "Պահպանված է")).foregroundStyle(.green) }
        }
        .navigationTitle(language.text("Training preferences", "Մարզման նախընտրություններ"))
        .onAppear {
            let p = store.data.collections["settings"]?["nativeProfile"] ?? .null
            equipment = p["equipment"].string ?? "gym"; days = p["days"].string ?? "3"
            priorities = p["priorities"].string ?? ""; excluded = p["disliked"].string ?? ""
            let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
            start = p["start"].string.flatMap(f.date(from:)) ?? Date()
        }
    }
}
