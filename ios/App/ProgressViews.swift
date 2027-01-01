import SwiftUI
import Charts
import TrainingCore

@MainActor
struct ProgressDashboard: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @State private var insights: TrainingInsights?
    @State private var error: String?
    var body: some View {
        List {
            if let month = MonthlyReport.latest(in: store.completed) {
                Section {
                    NavigationLink { MonthlyReportView(store: store, language: language) } label: { MonthlyReportLabel(month: month, language: language) }
                        .accessibilityIdentifier("monthly-report")
                }
            }
            Section {
                // Sleep is mostly a watch's doing, so it appears once there is some.
                ForEach(MetricKind.allCases.filter { $0 != .sleep || !store.data.records($0.rawValue).isEmpty }, id: \.rawValue) { kind in
                    NavigationLink { MeasurementsView(store: store, kind: kind, language: language) } label: { LatestMeasurement(data: store.data, kind: kind, language: language) }
                        .accessibilityIdentifier("metric-" + kind.rawValue)
                }
            }
            if let insights { InsightCharts(insights: insights, store: store, language: language) }
            if let error { Text(error).foregroundStyle(Color.secondaryText) }
        }.navigationTitle(language.text("Progress", "Առաջընթաց")).compactLargeTitle()
        .task(id: store.data) {
            let data = store.data
            do {
                let value = try await inBackground { try SharedTrainingAnalytics().analyze(data) }
                guard !Task.isCancelled else { return }
                insights = value; error = nil
            } catch { self.error = error.userMessage }
        }
    }
}

@MainActor
struct MeasurementsView: View {
    let store: WorkoutStore
    let kind: MetricKind
    let language: TrainingLanguage
    @State private var editor: MeasurementSelection?
    @State private var deleteID: String?
    @State private var outliers: [String: Double] = [:]
    @AppStorage(ChartPeriodPicker.key) private var period = ChartPeriod.threeMonths
    var body: some View {
        List {
            let records = store.data.records(kind.rawValue)
            let keys = records.keys.sorted(by: >)
            if kind == .inbody { NextScanSection(store: store, language: language) }
            if kind == .body { WaistToHeightSection(store: store, language: language) }
            trends
            if keys.isEmpty { Text(language.text("No entries yet", "Դեռ գրառումներ չկան")).foregroundStyle(Color.secondaryText) }
            ForEach(keys, id: \.self) { key in
                Button { editor = MeasurementSelection(id: key, record: records[key] ?? .null) } label: {
                    MeasurementRow(day: key, record: records[key] ?? .null, kind: kind, difference: outliers[key], language: language)
                }
                .rowActions(language, edit: { editor = MeasurementSelection(id: key, record: records[key] ?? .null) }, delete: { deleteID = key })
            }
        }
        .navigationTitle(kind.title(language))
        .navigationBarTitleDisplayMode(.inline)
        .task(id: store.data) { await refreshOutliers() }
        .toolbar { Button(language.text("Add", "Ավելացնել"), systemImage: "plus") { editor = MeasurementSelection(id: "", record: .object([:])) } }
        .sheet(item: $editor) { selection in MeasurementEditor(store: store, kind: kind, selection: selection, language: language) }
        .confirmationDialog(language.text("Delete entry?", "Ջնջե՞լ գրառումը"), isPresented: Binding(get: { deleteID != nil }, set: { if !$0 { deleteID = nil } }), titleVisibility: .visible) {
            Button(language.text("Delete", "Ջնջել"), role: .destructive) {
                if let id = deleteID { store.updateData { $0.setRecord(nil, id: id, collection: kind.rawValue) } }; deleteID = nil
            }
        }
    }
}

private extension MeasurementsView {
    var trends: some View {
        ForEach(kind.fields) { field in
            let points = store.data.series(kind, field: field.id)
            if points.count > 1 {
                Section(field.label(language)) {
                    if kind == .weights || kind == .sleep {
                        let shown = points.filter { period.includes($0.day) }
                        ChartPeriodPicker(period: $period, language: language)
                        if shown.isEmpty {
                            Text(language.text("No entries in this period.", "Այս ժամանակահատվածում գրառումներ չկան։")).foregroundStyle(Color.secondaryText)
                        } else { TrendChart(title: field.label(language), points: shown, language: language) }
                    } else { TrendChart(title: field.label(language), points: points, language: language) }
                }
            }
        }
    }

    /// Flags are advisory: when they cannot be calculated the entries are still listed without them.
    func refreshOutliers() async {
        guard kind == .weights else { return }
        let data = store.data
        let result = try? await inBackground { try SharedTrainingAnalytics().analyze(data).outliers }
        if !Task.isCancelled { outliers = result ?? [:] }
    }
}

/// A kind of measurement with its newest value.
private struct LatestMeasurement: View {
    let data: TrainingData
    let kind: MetricKind
    let language: TrainingLanguage

    var body: some View {
        let latest = kind.fields.lazy.compactMap { field in data.series(kind, field: field.id).last.map { (field: field, point: $0) } }.first
        HStack(spacing: 12) {
            IconTile(systemImage: symbol)
            AdaptiveRow {
                VStack(alignment: .leading, spacing: 2) {
                    Text(kind.title(language))
                    Text(latest.map { (kind == .weights || kind == .sleep ? "" : $0.field.label(language) + " · ") + language.day($0.point.day) } ?? language.text("No entries yet", "Դեռ գրառումներ չկան"))
                        .font(.caption).foregroundStyle(Color.secondaryText)
                }.frame(maxWidth: .infinity, alignment: .leading)
                if let latest {
                    Text(kind == .weights ? language.kilograms(latest.point.value, digits: 1) : kind == .sleep ? "\(language.number(latest.point.value)) \(language.text("h", "ժ"))" : language.number(latest.point.value)).font(.title3.bold()).monospacedDigit().lineLimit(1)
                }
            }
        }.accessibilityElement(children: .combine)
    }

    private var symbol: String {
        switch kind {
        case .weights: "scalemass.fill"
        case .body: "ruler.fill"
        case .inbody: "figure"
        case .sleep: "bed.double.fill"
        }
    }
}

/// One entry: its day and value side by side, or the day above several values.
private struct MeasurementRow: View {
    let day: String
    let record: JSONValue
    let kind: MetricKind
    /// Kilograms away from neighbouring weigh-ins, when that is unusual.
    let difference: Double?
    let language: TrainingLanguage

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if kind == .weights {
                AdaptiveRow {
                    Text(language.day(day)).foregroundStyle(Color.secondaryText)
                    Spacer()
                    Text(record["kg"].number.map { language.kilograms($0, digits: 1) } ?? "—").font(.title3.bold()).monospacedDigit()
                }
            } else {
                Text(language.day(day)).font(.headline)
                ForEach(kind.fields) { field in
                    if let value = record[field.id].number {
                        HStack { Text(field.label(language)); Spacer(); Text(language.number(value)).monospacedDigit() }.font(.subheadline)
                    }
                }
            }
            if let difference {
                Label(language.text("Unusual: ", "Անսովոր՝ ") + language.kilograms(difference, digits: 1, signed: true), systemImage: "exclamationmark.triangle")
                    .font(.caption).foregroundStyle(Color.caution)
            }
        }
        .foregroundStyle(Color.primary)
    }
}

/// Latest waist-to-height ratio, and the height it needs.
@MainActor
private struct WaistToHeightSection: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @State private var editedHeight: String?

    var body: some View {
        Section {
            LabeledContent(language.text("Height, cm", "Հասակ, սմ")) {
                TextField("—", text: Binding(get: { editedHeight ?? store.data.heightCm.map { language.number($0) } ?? "" }, set: { save($0) }))
                    .keyboardType(.decimalPad).multilineTextAlignment(.trailing).closesKeyboardOnTapOutside()
                    .accessibilityLabel(language.text("Height in centimeters", "Հասակը սանտիմետրերով")).accessibilityIdentifier("height")
            }
            if let result = store.data.waistToHeight {
                LabeledContent {
                    Text(result.ratio, format: .number.precision(.fractionLength(3)).locale(language.locale)).font(.title3.bold()).monospacedDigit()
                        .foregroundStyle(Color.primary)
                } label: {
                    Text(language.text("Waist / height", "Գոտկատեղ / հասակ"))
                    Text(language.day(result.day)).font(.caption)
                }.accessibilityIdentifier("waist-to-height")
            }
        } footer: {
            Text(store.data.waistToHeight == nil
                 ? language.text("Enter your height and a waist measurement to see their ratio.", "Մուտքագրիր հասակդ և գոտկատեղի չափումը՝ դրանց հարաբերությունը տեսնելու համար։")
                 : language.text("Threshold: ", "Շեմը՝ ") + WaistToHeight.threshold.formatted(.number.precision(.fractionLength(3)).locale(language.locale)))
        }
    }

    /// Keeps what is typed, and stores it once it is a possible height.
    private func save(_ text: String) {
        editedHeight = text
        guard let height = Double(userInput: text), TrainingData.heightRange.contains(height), height != store.data.heightCm else { return }
        store.updateData { $0.setRecord(.numeric(height), id: "heightCm", collection: "settings") }
    }
}

/// Optional date of the next InBody scan, shown on the program timeline.
@MainActor
private struct NextScanSection: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    private static let key = "nextInbodyDate"

    var body: some View {
        let scheduled = store.data.records("settings")[Self.key]?.string.flatMap(MetricService.date)
        Section {
            Toggle(language.text("Plan next scan", "Պլանավորել հաջորդ չափումը"), isOn: Binding(
                get: { scheduled != nil }, set: { set($0 ? Date() : nil) }
            ))
            if let scheduled {
                DatePicker(language.text("Next scan", "Հաջորդ չափումը"), selection: Binding(get: { scheduled }, set: { set($0) }), displayedComponents: .date)
            }
        }
    }

    private func set(_ date: Date?) {
        store.updateData { $0.setRecord(date.map { .string(MetricService.day($0)) } ?? .null, id: Self.key, collection: "settings") }
    }
}

struct MeasurementSelection: Identifiable { let id: String; let record: JSONValue }

@MainActor
struct MeasurementEditor: View {
    let store: WorkoutStore
    let kind: MetricKind
    let selection: MeasurementSelection
    let language: TrainingLanguage
    @State private var date = Date()
    @State private var values: [String: String] = [:]
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Form {
                if selection.id.isEmpty { DatePicker(language.text("Date", "Ամսաթիվ"), selection: $date, displayedComponents: .date) }
                else { Text(language.day(selection.id)) }
                NumericFields(fields: kind.fields, values: $values, language: language)
                if let error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle(kind.title(language))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(language.text("Cancel", "Չեղարկել")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(language.text("Save", "Պահպանել")) { save() } }
            }
            .onAppear { values = Dictionary(uniqueKeysWithValues: kind.fields.map { ($0.id, selection.record[$0.id].number.map { String($0) } ?? "") }) }
        }
    }
    private func save() {
        do {
            let id = selection.id.isEmpty ? MetricService.day(date) : selection.id
            if selection.id.isEmpty && store.data.records(kind.rawValue)[id] != nil { throw DataError.conflict(id) }
            let record = try MetricService().record(kind: kind, date: id, values: values, original: selection.record)
            if store.updateData({ $0.setRecord(record, id: id, collection: kind.rawValue) }) { dismiss() }
            else { error = store.errorMessage }
        } catch { self.error = error.userMessage }
    }
}

struct NumericFields: View {
    let fields: [MetricField]
    @Binding var values: [String: String]
    let language: TrainingLanguage
    var body: some View {
        ForEach(fields) { field in
            VStack(alignment: .leading) {
                Text(field.label(language)).font(.caption).foregroundStyle(Color.secondaryText)
                TextField("—", text: Binding(get: { values[field.id, default: ""] }, set: { values[field.id] = $0 }))
                    .keyboardType(.decimalPad).closesKeyboardOnTapOutside().accessibilityLabel(field.label(language))
            }
        }
    }
}
