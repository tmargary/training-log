import SwiftUI
import Charts
import TrainingCore

private func chartDate(_ value: String) -> Date {
    MetricService.date(value) ?? .distantPast
}

private extension View {
    /// Reads a chart as one element: its name and how the value moved from first to last entry.
    func chartSummary(_ title: String, values: [Double], language: TrainingLanguage) -> some View {
        let style = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(1))
        let ends = [values.first, values.last].compactMap { $0?.formatted(style) }
        let separator = language.text(" kg to ", " կգ-ից ")
        return accessibilityElement(children: .ignore)
            .accessibilityLabel(title)
            .accessibilityValue(ends.joined(separator: separator) + language.text(" kg", " կգ"))
    }
}

struct InsightCharts: View {
    let insights: TrainingInsights
    let catalog: [ExerciseDefinition]
    let language: TrainingLanguage

    private func name(_ id: String) -> String { catalog.first { $0.id == id }?.name(language) ?? id }

    var body: some View {
        Section(language.text("Weight trend", "Քաշի միտում")) {
            if insights.weights.isEmpty { Text(language.text("Add weigh-ins to see your trend.", "Միտումը տեսնելու համար ավելացրու կշռումներ։")) }
            else {
                Chart(insights.weights) { point in
                    PointMark(x: .value("Date", chartDate(point.date)), y: .value("kg", point.kg)).foregroundStyle(.secondary)
                    LineMark(x: .value("Date", chartDate(point.date)), y: .value("kg", point.avg)).foregroundStyle(.mint)
                }.frame(height: 170).chartYScale(domain: .automatic(includesZero: false))
                    .chartSummary(language.text("Weight trend", "Քաշի միտում"), values: insights.weights.map(\.avg), language: language)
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
                    Text(name(series.id)).font(.headline)
                    Text(language.text("Best", "Լավագույն") + ": \(series.best.v.formatted(.number.precision(.fractionLength(1)))) kg")
                    if series.ser.count > 1 {
                        Chart(Array(series.ser.enumerated()), id: \.offset) { _, point in
                            LineMark(x: .value("Date", chartDate(point.date)), y: .value("kg", point.v))
                            PointMark(x: .value("Date", chartDate(point.date)), y: .value("kg", point.v))
                        }.frame(height: 130).chartYScale(domain: .automatic(includesZero: false))
                            .chartSummary(name(series.id), values: series.ser.map(\.v), language: language)
                    }
                }.padding(.vertical, 6)
            }
        }
    }
}
