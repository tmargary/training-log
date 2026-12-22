import SwiftUI
import Charts
import TrainingCore

private func chartDate(_ value: String) -> Date {
    let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
    return f.date(from: value) ?? .distantPast
}

struct InsightCharts: View {
    let insights: TrainingInsights
    let catalog: [ExerciseDefinition]
    let language: TrainingLanguage
    var body: some View {
        Section(language.text("Weight trend", "Քաշի միտում")) {
            if insights.weights.isEmpty { Text(language.text("Add weigh-ins to see your trend.", "Միտումը տեսնելու համար ավելացրու կշռումներ։")) }
            else {
                Chart(insights.weights) { point in
                    PointMark(x: .value("Date", chartDate(point.date)), y: .value("kg", point.kg)).foregroundStyle(.secondary)
                    LineMark(x: .value("Date", chartDate(point.date)), y: .value("kg", point.avg)).foregroundStyle(.mint)
                }.frame(height: 170).chartYScale(domain: .automatic(includesZero: false))
                Text(language.text("Dots: recorded weight. Line: 14-day average.", "Կետեր՝ գրանցված քաշ։ Գիծ՝ 14-օրյա միջին։")).font(.caption)
            }
            if insights.trend.enough, let rate = insights.trend.kgWk {
                LabeledContent(language.text("Weekly change · kg", "Շաբաթական փոփոխություն · կգ"), value: rate.formatted(.number.precision(.fractionLength(2))))
                if let error = insights.trend.se { LabeledContent(language.text("Uncertainty · %/week", "Անորոշություն · %/շաբաթ"), value: error.formatted(.number.precision(.fractionLength(2)))) }
            } else { Text(language.text("A trend needs at least 6 weigh-ins spanning 14 days.", "Միտումը պահանջում է առնվազն 6 կշռում՝ 14 օրվա ընթացքում։")).font(.caption) }
            if insights.trend.excl > 0 { Text(language.text("Excluded weigh-ins", "Բացառված կշռումներ") + ": \(insights.trend.excl)").font(.caption) }
        }
        Section(language.text("Strength progress · estimated 1RM", "Ուժային առաջընթաց · գնահատված 1RM")) {
            if insights.strength.isEmpty { Text(language.text("Log weighted sets to see strength progress.", "Ուժային առաջընթացը տեսնելու համար գրանցիր քաշով մոտեցումներ։")) }
            ForEach(insights.strength) { series in
                VStack(alignment: .leading, spacing: 6) {
                    Text(catalog.first { $0.id == series.id }?.name(language) ?? series.id).font(.headline)
                    Text(language.text("Best", "Լավագույն") + ": \(series.best.v.formatted(.number.precision(.fractionLength(1)))) kg")
                    if series.ser.count > 1 {
                        Chart(Array(series.ser.enumerated()), id: \.offset) { _, point in
                            LineMark(x: .value("Date", chartDate(point.date)), y: .value("kg", point.v))
                            PointMark(x: .value("Date", chartDate(point.date)), y: .value("kg", point.v))
                        }.frame(height: 130).chartYScale(domain: .automatic(includesZero: false))
                    }
                }.padding(.vertical, 6)
            }
        }
    }
}

@MainActor
struct NutritionHistoryView: View {
    @ObservedObject var store: WorkoutStore
    let language: TrainingLanguage
    var body: some View {
        List {
            let changes = store.data.collections["settings"]?["nutritionChanges"].array ?? []
            if changes.isEmpty { Text(language.text("No target changes yet", "Նպատակների փոփոխություններ դեռ չկան")) }
            ForEach(Array(changes.reversed().enumerated()), id: \.offset) { _, entry in
                Section(entry["date"].string ?? "") {
                    ForEach(NutritionService.fields) { field in
                        if let number = entry["targets"][field.id].number { LabeledContent(field.label(language), value: number.formatted()) }
                    }
                }
            }
        }.navigationTitle(language.text("Target history", "Նպատակների պատմություն"))
    }
}

@MainActor
struct NutritionEventsView: View {
    @ObservedObject var store: WorkoutStore
    let language: TrainingLanguage
    @State private var type = "sick"
    @State private var date = Date()
    private var names: [(String, String)] { [("sick", language.text("Illness", "Հիվանդություն")), ("travel", language.text("Travel", "Ճանապարհորդություն")), ("creatine_start", language.text("Started creatine", "Կրեատինի ընդունման սկիզբ")), ("creatine_stop", language.text("Stopped creatine", "Կրեատինի ընդունման դադար"))] }
    var body: some View {
        Form {
            Section {
                Picker(language.text("Event", "Իրադարձություն"), selection: $type) { ForEach(names, id: \.0) { Text($0.1).tag($0.0) } }
                DatePicker(language.text("Date", "Ամսաթիվ"), selection: $date, displayedComponents: .date)
                Button(language.text("Log event", "Գրանցել իրադարձություն")) {
                    store.updateData { data in
                        var settings = data.records("settings"), events = settings["events"]?.array ?? []
                        let day = MetricService.day(date)
                        guard !events.contains(where: { $0["date"].string == day && $0["type"].string == type }) else { return }
                        events.append(.object(["date": .string(day), "type": .string(type), "at": .numeric(Date().timeIntervalSince1970 * 1000)]))
                        settings["events"] = .array(events); data.collections["settings"] = .object(settings)
                    }
                }
            }
            Section(language.text("Events affecting weight trends", "Քաշի միտման վրա ազդող իրադարձություններ")) {
                let events = store.data.collections["settings"]?["events"].array ?? []
                ForEach(Array(events.enumerated()), id: \.offset) { index, event in
                    HStack {
                        Text(names.first { $0.0 == event["type"].string }?.1 ?? event["type"].string ?? "")
                        Spacer(); Text(event["date"].string ?? "").foregroundStyle(.secondary)
                    }.swipeActions {
                        Button(role: .destructive) {
                            store.updateData { data in
                                var settings = data.records("settings"), current = settings["events"]?.array ?? []
                                guard current.indices.contains(index), current[index] == event else { throw DataError.changedSincePreview }
                                current.remove(at: index); settings["events"] = .array(current); data.collections["settings"] = .object(settings)
                            }
                        } label: { Label(language.text("Delete", "Ջնջել"), systemImage: "trash") }
                    }
                }
            }
        }.navigationTitle(language.text("Weight events", "Քաշի իրադարձություններ"))
    }
}
