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
