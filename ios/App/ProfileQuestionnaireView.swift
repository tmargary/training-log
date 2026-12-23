import SwiftUI
import TrainingCore

private struct ProfileSection: Decodable, Identifiable {
    struct Field: Decodable, Identifiable {
        struct Option: Decodable, Identifiable { let id: String; let en: String; let hy: String }
        let id: String; let en: String; let hy: String; let kind: String; let options: [Option]
    }
    let id: String; let en: String; let hy: String; let fields: [Field]
}

@MainActor
struct ProfileQuestionnaireView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @State private var sections: [ProfileSection] = []
    @State private var values: [String: String] = [:]
    @State private var saved = false
    @State private var error: String?
    var body: some View {
        Form {
            Section { Text(language.text("Leave unknown answers blank. Your answers stay on this iPhone and in your exports.", "Անհայտ պատասխանները թող դատարկ։ Պատասխանները մնում են այս iPhone-ում և արտահանվող պահուստներում։")) }
            ForEach(sections) { section in
                Section(language.text(section.en, section.hy)) {
                    ForEach(section.fields) { field in
                        let binding = Binding(get: { values[field.id, default: ""] }, set: { values[field.id] = String($0.prefix(4000)); saved = false })
                        if field.kind == "choice" {
                            Picker(language.text(field.en, field.hy), selection: binding) {
                                Text("—").tag("")
                                ForEach(field.options) { Text(language.text($0.en, $0.hy)).tag($0.id) }
                            }
                        } else {
                            VStack(alignment: .leading) {
                                Text(language.text(field.en, field.hy)).font(.caption).foregroundStyle(Color.secondaryText)
                                TextField(field.kind == "date" ? "YYYY-MM-DD" : "—", text: binding, axis: .vertical)
                                    .accessibilityLabel(language.text(field.en, field.hy))
                            }
                        }
                    }
                }
            }
            if let error { Text(error).foregroundStyle(.red) }
            if saved { Text(language.text("Saved", "Պահպանված է")).foregroundStyle(Color.success) }
        }
        .navigationTitle(language.text("Your profile", "Քո պրոֆիլը"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button(language.text("Save", "Պահպանել")) {
                saved = store.updateData { data in
                    var settings = data.records("settings"), profile = settings["nativeProfile"]?.object ?? [:]
                    for (key, value) in values { profile[key] = .string(value) }
                    settings["nativeProfile"] = .object(profile); data.collections["settings"] = .object(settings)
                }
            }.disabled(sections.isEmpty)
        }
        .task {
            do {
                guard let url = Bundle.main.url(forResource: "ProfileFields", withExtension: "json") else { throw CocoaError(.fileNoSuchFile) }
                sections = try JSONDecoder().decode([ProfileSection].self, from: Data(contentsOf: url))
                values = (store.data.collections["settings"]?["nativeProfile"].object ?? [:]).compactMapValues(\.string)
            } catch { self.error = error.userMessage }
        }
    }
}
