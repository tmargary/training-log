import SwiftUI
import Charts
import TrainingCore

@MainActor
struct ProgressDashboard: View {
    @ObservedObject var store: WorkoutStore
    let language: TrainingLanguage
    @State private var insights: TrainingInsights?
    @State private var error: String?
    var body: some View {
        List {
            Section {
                ForEach(MetricKind.allCases, id: \.rawValue) { kind in
                    NavigationLink(kind.title(language)) { MeasurementsView(store: store, kind: kind, language: language) }
                }
                NavigationLink(language.text("Nutrition", "Սնունդ")) { NutritionView(store: store, language: language) }
            }
            if let insights { InsightCharts(insights: insights, catalog: store.catalog, language: language) }
            if let error { Text(error).foregroundStyle(.secondary) }
        }.navigationTitle(language.text("Progress", "Առաջընթաց"))
        .task(id: store.data) {
            let data = store.data
            do {
                let value = try await Task.detached { try SharedTrainingAnalytics().analyze(data) }.value
                guard !Task.isCancelled else { return }
                insights = value; error = nil
            } catch { self.error = error.localizedDescription }
        }
    }
}

@MainActor
struct MeasurementsView: View {
    @ObservedObject var store: WorkoutStore
    let kind: MetricKind
    let language: TrainingLanguage
    @State private var editor: MeasurementSelection?
    @State private var deleteID: String?
    var body: some View {
        List {
            let records = store.data.records(kind.rawValue)
            let keys = records.keys.sorted(by: >)
            if keys.isEmpty { Text(language.text("No entries yet", "Դեռ գրառումներ չկան")) }
            ForEach(keys, id: \.self) { key in
                Button { editor = MeasurementSelection(id: key, record: records[key] ?? .null) } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(key).font(.headline)
                        ForEach(kind.fields) { field in
                            if let n = records[key]?[field.id].number {
                                HStack { Text(field.label(language)); Spacer(); Text(n, format: .number) }.font(.subheadline)
                            }
                        }
                    }.foregroundStyle(.primary)
                }.swipeActions { Button(role: .destructive) { deleteID = key } label: { Label(language.text("Delete", "Ջնջել"), systemImage: "trash") } }
            }
        }
        .navigationTitle(kind.title(language))
        .toolbar { Button(language.text("Add", "Ավելացնել"), systemImage: "plus") { editor = MeasurementSelection(id: "", record: .object([:])) } }
        .sheet(item: $editor) { selection in MeasurementEditor(store: store, kind: kind, selection: selection, language: language) }
        .confirmationDialog(language.text("Delete entry?", "Ջնջե՞լ գրառումը"), isPresented: Binding(get: { deleteID != nil }, set: { if !$0 { deleteID = nil } }), titleVisibility: .visible) {
            Button(language.text("Delete", "Ջնջել"), role: .destructive) {
                if let id = deleteID { store.updateData { $0.setRecord(nil, id: id, collection: kind.rawValue) } }; deleteID = nil
            }
        }
    }
}

struct MeasurementSelection: Identifiable { let id: String; let record: JSONValue }

@MainActor
struct MeasurementEditor: View {
    @ObservedObject var store: WorkoutStore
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
                else { Text(selection.id) }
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
        } catch { self.error = error.localizedDescription }
    }
}

struct NumericFields: View {
    let fields: [MetricField]
    @Binding var values: [String: String]
    let language: TrainingLanguage
    var body: some View {
        ForEach(fields) { field in
            VStack(alignment: .leading) {
                Text(field.label(language)).font(.caption).foregroundStyle(.secondary)
                TextField("—", text: Binding(get: { values[field.id, default: ""] }, set: { values[field.id] = $0 }))
                    .keyboardType(.decimalPad).accessibilityLabel(field.label(language))
            }
        }
    }
}

@MainActor
struct NutritionView: View {
    @ObservedObject var store: WorkoutStore
    let language: TrainingLanguage
    @State private var values: [String: String] = [:]
    @State private var saved = false
    @State private var displayMode = "hand"
    var body: some View {
        Form {
            Section {
                NavigationLink(language.text("Target history", "Նպատակների պատմություն")) { NutritionHistoryView(store: store, language: language) }
                NavigationLink(language.text("Weight events", "Քաշի իրադարձություններ")) { NutritionEventsView(store: store, language: language) }
            }
            Section(language.text("Daily targets", "Օրական նպատակներ")) {
                NumericFields(fields: NutritionService.fields, values: $values, language: language)
                Button(language.text("Save targets", "Պահպանել նպատակները")) { save() }
                if saved { Text(language.text("Saved", "Պահպանված է")).foregroundStyle(.green) }
            }
            Section(language.text("Example meal split", "Օրինակային բաժանում ըստ սնունդների")) {
                Picker(language.text("Display", "Ցուցադրում"), selection: $displayMode) {
                    Text(language.text("Hand portions", "Ձեռքի չափաբաժիններ")).tag("hand")
                    Text(language.text("Grams", "Գրամներ")).tag("grams")
                }.pickerStyle(.segmented)
                let target = store.data.collections["settings"]?["nutritionTargets"] ?? .null
                ForEach(0..<4, id: \.self) { meal in
                    VStack(alignment: .leading) {
                        Text([language.text("Breakfast", "Նախաճաշ"), language.text("Lunch", "Ճաշ"), language.text("Around your workout", "Մարզման շուրջ"), language.text("Dinner", "Ընթրիք")][meal]).font(.headline)
                        ForEach(Array((displayMode == "hand" ? Array(NutritionService.fields.suffix(4)) : Array(NutritionService.fields[2...4])).enumerated()), id: \.element.id) { column, field in
                            if let total = target[field.id].number {
                                let split = NutritionService().meals(total: total, column: column)
                                if split.count == 4 { LabeledContent(field.label(language), value: split[meal].formatted()) }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(language.text("Nutrition", "Սնունդ"))
        .onAppear {
            let target = store.data.collections["settings"]?["nutritionTargets"] ?? .null
            values = Dictionary(uniqueKeysWithValues: NutritionService.fields.map { ($0.id, target[$0.id].number.map { String($0) } ?? "") })
            displayMode = store.data.collections["settings"]?["nutritionDisplay"].string ?? "hand"
        }
        .onChange(of: displayMode) {
            store.updateData { data in
                var settings = data.records("settings"); settings["nutritionDisplay"] = .string(displayMode); data.collections["settings"] = .object(settings)
            }
        }
    }
    private func save() {
        do {
            var settings = store.data.records("settings")
            let target = try NutritionService().targets(values, original: settings["nutritionTargets"] ?? .null)
            if settings["nutritionTargets"] != target {
                var changes = settings["nutritionChanges"]?.array ?? []
                changes.append(.object(["date": .string(MetricService.day(Date())), "targets": target]))
                settings["nutritionChanges"] = .array(changes)
                settings["nutritionTargets"] = target
            }
            saved = store.updateData { $0.collections["settings"] = .object(settings) }
        } catch { store.errorMessage = error.localizedDescription }
    }
}
