import SwiftUI
import UniformTypeIdentifiers
import TrainingCore

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var bytes: Data
    init(bytes: Data) { self.bytes = bytes }
    init(configuration: ReadConfiguration) throws { bytes = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: bytes) }
}

@MainActor
struct BackupView: View {
    let store: WorkoutStore
    let language: TrainingLanguage
    @State private var picking = false
    @State private var exporting = false
    @State private var document = BackupDocument(bytes: Data())
    @State private var plan: ImportPlan?
    @State private var matching = ExerciseMatchingModel()
    @State private var confirmUndo = false
    @State private var status: String?
    /// A file whose records differ from this device, waiting for the choice to replace everything.
    @State private var conflicting: Data?

    var body: some View {
        Form {
            Section {
                NavigationLink(language.text("Daily backups", "Ամենօրյա պահուստներ")) { DailyBackupsView(store: store, language: language) }
                    .accessibilityIdentifier("daily-backups")
            }
            Section {
                Button(language.text("Import JSON backup", "Ներմուծել JSON պահուստը")) {
                    if let bytes = UITestSupport.importFile { review(bytes) } else { picking = true }
                }
                    .accessibilityIdentifier("import-backup")
                Button(language.text("Export all data", "Արտահանել բոլոր տվյալները")) {
                    do { document = BackupDocument(bytes: try BackupService().export(store.data)); exporting = true }
                    catch { store.errorMessage = error.userMessage }
                }.accessibilityIdentifier("export-backup")
                Button(language.text("Export for web app", "Արտահանել վեբ հավելվածի համար")) {
                    do { document = BackupDocument(bytes: try BackupService().exportWeb(store.data)); exporting = true }
                    catch { store.errorMessage = error.userMessage }
                }
            } footer: {
                Text(language.text("Import a JSON backup or a recovery bundle from the web app, or a backup from this app. Review the preview before saving. Existing records are never overwritten.", "Ներմուծիր վեբ հավելվածի JSON պահուստը կամ վերականգնման ֆայլը, կամ այս հավելվածի պահուստը։ Պահպանելուց առաջ ստուգիր նախադիտումը։ Առկա գրառումները չեն վերագրվում։"))
            }
            if let plan {
                Section(language.text("Import preview", "Ներմուծման նախադիտում")) {
                    if let replaced = plan.replacedWorkouts {
                        LabeledContent(language.text("Workouts to be replaced", "Փոխարինվող մարզումներ"), value: "\(replaced)").foregroundStyle(Color.caution)
                    }
                    LabeledContent(language.text("New workouts", "Նոր մարզումներ"), value: "\(plan.addedWorkouts)")
                    LabeledContent(language.text("Already imported", "Արդեն ներմուծված"), value: "\(plan.skippedWorkouts)")
                    LabeledContent(language.text("Other new records", "Այլ նոր գրառումներ"), value: "\(plan.addedRecords)")
                    if plan.setsNeedingReview > 0 {
                        LabeledContent(language.text("Sets to review", "Ստուգման ենթակա մոտեցումներ"), value: "\(plan.setsNeedingReview)")
                        Text(language.text("Their reps or time are unclear in the file. They keep the original note, and you can fill in the values in History.",
                                           "Դրանց կրկնությունները կամ տևողությունը ֆայլում հստակ չեն։ Սկզբնական գրառումը կպահպանվի, իսկ արժեքները կարող ես լրացնել պատմության մեջ։"))
                            .font(.footnote).foregroundStyle(Color.secondaryText)
                    }
                    if plan.keptRecords > 0 {
                        LabeledContent(language.text("Different here, kept as they are", "Այստեղ տարբերվող, անփոփոխ մնացած"), value: "\(plan.keptRecords)")
                    }
                    if plan.differingWorkouts > 0 {
                        LabeledContent(language.text("Workouts with several versions", "Մի քանի տարբերակով մարզումներ"), value: "\(plan.differingWorkouts)")
                        Text(language.text("The most complete version of each workout was chosen.", "Յուրաքանչյուր մարզման համար ընտրվել է ամենաամբողջական տարբերակը։"))
                            .font(.footnote).foregroundStyle(Color.secondaryText)
                    }
                }
                if !matching.items.isEmpty {
                    Section {
                        ExerciseMatchRows(store: store, model: matching, language: language)
                    } header: { Text(language.text("Exercise names", "Վարժությունների անուններ")) } footer: {
                        Text(language.text("These names are new here. Tap one to change what it becomes.", "Այս անունները նոր են այստեղ։ Սեղմիր՝ ընտրելու, թե որ վարժությունը կդառնան։"))
                    }
                }
                Section {
                    Button(language.text("Import", "Ներմուծել")) { confirm(plan) }
                        .disabled(!matching.isReady).accessibilityIdentifier("confirm-import")
                    Button(language.text("Cancel", "Չեղարկել"), role: .cancel) { self.plan = nil }
                }
            }
            Section {
                Button(language.text("Undo last import or merge", "Հետարկել վերջին ներմուծումը կամ միավորումը"), role: .destructive) { confirmUndo = true }
            } footer: {
                Text(language.text("Undo is available until your data changes again. Export first if you need a separate recovery copy.", "Հետարկել կարելի է մինչև տվյալների հաջորդ փոփոխությունը։ Առանձին պահուստի համար նախ արտահանիր։"))
            }
            if let status { Section { Text(status) } }
        }
        .searchesMatches(of: matching, store: store, language: language)
        .motion(Motion.enter, value: plan == nil)
        .motion(Motion.enter, value: status)
        .sensoryFeedback(.success, trigger: status) { _, new in new != nil }
        .navigationTitle(language.text("Data & backups", "Տվյալներ և պահուստներ"))
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(isPresented: $picking, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                guard size <= 50_000_000 else { throw DataError.invalid("file size (maximum 50 MB)") }
                review(try Data(contentsOf: url))
            } catch { store.errorMessage = error.userMessage }
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: "training-log-backup") { result in
            if case .failure(let error) = result { store.errorMessage = error.userMessage }
        }
        .confirmationDialog(language.text("This file differs from the data on your iPhone", "Այս ֆայլը տարբերվում է iPhone-ի տվյալներից"),
                            isPresented: Binding(get: { conflicting != nil }, set: { if !$0 { conflicting = nil } }), titleVisibility: .visible, presenting: conflicting) { bytes in
            Button(language.text("Replace everything", "Փոխարինել ամբողջը"), role: .destructive) {
                do { plan = try store.previewReplacement(bytes) } catch { store.errorMessage = error.userMessage }
            }
        } message: { _ in
            Text(language.text("Replacing removes all current data and uses the file instead. You will see a preview first.",
                               "Փոխարինելիս ընթացիկ բոլոր տվյալները կհեռացվեն, և կօգտագործվի ֆայլը։ Նախ կտեսնես նախադիտումը։"))
        }
        .confirmationDialog(language.text("Undo the last import or merge?", "Հետարկե՞լ վերջին ներմուծումը կամ միավորումը"), isPresented: $confirmUndo, titleVisibility: .visible) {
            Button(language.text("Undo", "Հետարկել"), role: .destructive) { store.undoImport(); plan = nil }
        }
        .task(id: plan?.id) { if let plan { await matching.load(from: store, plan: plan) } }
    }

    private func review(_ bytes: Data) {
        status = nil
        do { plan = try store.previewImport(bytes) }
        catch DataError.conflict { conflicting = bytes }
        catch { store.errorMessage = error.userMessage }
    }

    private func confirm(_ plan: ImportPlan) {
        do {
            guard store.importData(try plan.merging(matching.links)) else { return }
            self.plan = nil
            status = language.text("Import completed.", "Ներմուծումն ավարտված է։")
        } catch { store.errorMessage = error.userMessage }
    }
}
