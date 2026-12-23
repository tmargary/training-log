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
    @State private var confirmUndo = false
    @State private var status: String?

    var body: some View {
        Form {
            Section {
                Button(language.text("Import JSON backup", "Ներմուծել JSON պահուստը")) { picking = true }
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
                    Button(language.text("Import", "Ներմուծել")) {
                        if store.importData(plan) {
                            self.plan = nil
                            status = language.text("Import completed.", "Ներմուծումն ավարտված է։")
                        }
                    }.accessibilityIdentifier("confirm-import")
                    Button(language.text("Cancel", "Չեղարկել"), role: .cancel) { self.plan = nil }
                }
            }
            Section {
                Button(language.text("Undo last import", "Հետարկել վերջին ներմուծումը"), role: .destructive) { confirmUndo = true }
            } footer: {
                Text(language.text("Undo is available until you change your data after importing. Export first if you need a separate recovery copy.", "Ներմուծումը կարելի է հետարկել մինչև տվյալների հաջորդ փոփոխությունը։ Առանձին պահուստի համար նախ արտահանիր։"))
            }
            if let status { Section { Text(status) } }
        }
        .motion(Motion.enter, value: plan == nil)
        .motion(Motion.enter, value: status)
        .sensoryFeedback(.success, trigger: status) { _, new in new != nil }
        .navigationTitle(language.text("Data & backups", "Տվյալներ և պահուստներ"))
        .fileImporter(isPresented: $picking, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                guard size <= 50_000_000 else { throw DataError.invalid("file size (maximum 50 MB)") }
                plan = try store.previewImport(Data(contentsOf: url)); status = nil
            } catch { store.errorMessage = error.userMessage }
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: "training-log-backup") { result in
            if case .failure(let error) = result { store.errorMessage = error.userMessage }
        }
        .confirmationDialog(language.text("Undo the last import?", "Հետարկե՞լ վերջին ներմուծումը"), isPresented: $confirmUndo, titleVisibility: .visible) {
            Button(language.text("Undo import", "Հետարկել ներմուծումը"), role: .destructive) { store.undoImport(); plan = nil }
        }
    }
}
