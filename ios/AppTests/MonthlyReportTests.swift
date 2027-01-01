import Foundation
import SwiftUI
import Testing
import TrainingCore
@testable import TrainingLog

/// The picture that the monthly report shares. Nobody sees it before it is sent, so an empty or cut one would go unnoticed.
@MainActor
struct MonthlyReportTests {
    private let store: WorkoutStore

    init() throws {
        store = try WorkoutStore(repository: LocalWorkoutRepository(inMemory: true), catalog: WorkoutStore.bundledCatalog())
        let sessions = [(11, 9, 60.0), (12, 7, 62.5), (12, 14, 65)].map { month, day, weight in
            let start = Calendar.current.date(from: DateComponents(year: 2026, month: month, day: day, hour: 18))!.timeIntervalSince1970 * 1000
            let exercises = [("bench", weight), ("squat", weight + 20), ("lat_pd", weight), ("cs_row", weight)].map { id, load in
                ["ex": id, "sets": (1...3).map { ["done": true, "w": load, "r": 8, "rir": 2, "at": start + Double($0) * 180_000] as [String: Any] }] as [String: Any]
            }
            return ["id": "report-\(month)-\(day)", "day": "A", "status": "done", "startedAt": start, "finishedAt": start + 4_500_000, "exercises": exercises] as [String: Any]
        }
        let backup: [String: Any] = ["app": "w26", "version": 1, "sessions": Dictionary(uniqueKeysWithValues: sessions.map { ($0["id"] as! String, $0) })]
        #expect(store.importData(try store.previewImport(JSONSerialization.data(withJSONObject: backup))))
    }

    private func report(month: Int) throws -> MonthlyReport {
        let calendar = Calendar.current
        let day = try #require(calendar.date(from: DateComponents(year: 2026, month: month, day: 1))), now = try #require(calendar.date(from: DateComponents(year: 2027, month: 1, day: 3)))
        return MonthlyReport(month: day, workouts: store.completed, profiles: store.profiles, aliases: store.aliases, now: now)
    }

    @Test(arguments: [TrainingLanguage.en, .hy]) func `the picture to share shows the month`(_ language: TrainingLanguage) throws {
        let december = try report(month: 12)
        #expect(december.totals.workouts == 2 && december.totals.minutes == 150 && december.recordCount > 0)
        let full = try #require(ReportPicture(report: december, language: language, measure: store.measure))
        let image = try #require(UIImage(data: full.bytes)?.cgImage)
        #expect(image.width == 390 * 3 && image.height > 400 * 3)
        #expect(full.name == "amoor-2026-12.png")
        // The first month has no records, so its picture is shorter: nothing is drawn in a fixed frame that could cut it.
        let first = try #require(ReportPicture(report: report(month: 11), language: language, measure: store.measure))
        #expect(try #require(UIImage(data: first.bytes)?.cgImage).height < image.height)
        #expect(Self.brightShare(of: image) > 0.01, "The text and the chart are missing")
    }

    /// How much of the dark picture is light.
    private static func brightShare(of image: CGImage) -> Double {
        let width = image.width / 4, height = image.height / 4
        var greys = [UInt8](repeating: 0, count: width * height)
        greys.withUnsafeMutableBytes { bytes in
            CGContext(data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)?
                .draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return Double(greys.count { $0 > 140 }) / Double(greys.count)
    }

    @Test func `totals, records and comparisons are put into words`() throws {
        let december = try report(month: 12)
        #expect(TrainingLanguage.en.duration(minutes: 123) == "2 h 3 min" && TrainingLanguage.en.duration(minutes: 120) == "2 h" && TrainingLanguage.en.duration(minutes: 45) == "45 min")
        #expect(TrainingLanguage.hy.duration(minutes: 123) == "2 ժ 3 րոպե")
        #expect(TrainingLanguage.en.comparison(of: december) == "Compared with November.")
        #expect(TrainingLanguage.en.comparison(of: try report(month: 11)) == nil)
        let bench = try #require(december.records.first { $0.exercise.id == "bench" }), measure = store.measure(of: bench.exercise)
        #expect(bench.records.first?.text(measure, .en) == "Weight: 65 kg" && bench.records.first?.gain(measure, .en) == "+5 kg")
        let held = MonthlyReport.Record(kind: .amount, style: .standard, now: 90, before: 60)
        #expect(held.text(SetMeasure(unit: .s), .en) == "Longest: 90 Seconds" && held.gain(SetMeasure(unit: .s), .en) == nil)
    }
}
