import Charts
import SwiftUI
import TrainingCore

/// Body weight with its 14-day average, and the strength trend of every exercise.
@MainActor
struct InsightCharts: View {
    let insights: TrainingInsights
    let store: WorkoutStore
    let language: TrainingLanguage
    @State private var showsAll = false
    @AppStorage(ChartPeriodPicker.key) private var period = ChartPeriod.threeMonths
    private static let shown = 8

    var body: some View {
        weightTrend
        strength
    }

    private var weightTrend: some View {
        Section {
            if insights.weights.isEmpty {
                Text(language.text("Add weigh-ins to see your trend.", "Միտումը տեսնելու համար ավելացրու կշռումներ։")).foregroundStyle(Color.secondaryText)
            } else {
                // The averages are calculated from everything; the period only chooses what is drawn.
                let weights = insights.weights.filter { period.includes($0.date) }
                ChartPeriodPicker(period: $period, language: language)
                if weights.isEmpty {
                    Text(language.text("No weigh-ins in this period.", "Այս ժամանակահատվածում կշռումներ չկան։")).foregroundStyle(Color.secondaryText)
                } else {
                    Chart(weights) { point in
                        let date = MetricService.date(point.date) ?? .distantPast
                        PointMark(x: .value("Date", date), y: .value("kg", point.kg)).symbolSize(24).foregroundStyle(Color.secondary.opacity(0.6))
                        LineMark(x: .value("Date", date), y: .value("kg", point.avg))
                            .interpolationMethod(.monotone).lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round)).foregroundStyle(.mint)
                    }
                    .frame(height: 180).chartYScale(domain: .automatic(includesZero: false)).chartXScale(range: .plotDimension(padding: 8))
                    .padding(.vertical, 8)
                    .chartSummary(language.text("Weight trend", "Քաշի միտում"), values: weights.map(\.avg), language: language)
                }
            }
            if insights.trend.enough, let rate = insights.trend.kgWk {
                LabeledContent(language.text("Weekly change", "Շաբաթական փոփոխություն")) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(language.kilograms(rate, digits: 2, signed: true)).font(.headline).foregroundStyle(Color.primary)
                        if let percent = insights.trend.pct {
                            Text(language.percent(percent) + (insights.trend.se.map { " ± " + language.number($0, digits: 1) } ?? "")).font(.caption).foregroundStyle(Color.secondaryText)
                        }
                    }.monospacedDigit()
                }.accessibilityElement(children: .combine)
            }
        } header: {
            Text(language.text("Weight trend", "Քաշի միտում"))
        } footer: {
            Text(explanation)
        }
    }

    private var explanation: String {
        var lines: [String] = []
        if !insights.weights.isEmpty { lines.append(language.text("Dots: recorded weight. Line: 14-day average.", "Կետեր՝ գրանցված քաշ։ Գիծ՝ 14-օրյա միջին։")) }
        if !insights.trend.enough { lines.append(language.text("A trend needs at least 6 weigh-ins spanning 14 days.", "Միտումը պահանջում է առնվազն 6 կշռում՝ 14 օրվա ընթացքում։")) }
        if insights.trend.excl > 0 { lines.append(language.text("Excluded weigh-ins", "Բացառված կշռումներ") + ": \(insights.trend.excl)") }
        return lines.joined(separator: "\n")
    }

    private var strength: some View {
        // Exercises trained recently matter most. The name keeps equal days in a steady order.
        let series = insights.strength.sorted { ($0.ser.last?.date ?? "", $1.id) > ($1.ser.last?.date ?? "", $0.id) }
        return Section {
            if series.isEmpty { Text(language.text("Log weighted sets to see strength progress.", "Ուժային առաջընթացը տեսնելու համար գրանցիր քաշով մոտեցումներ։")).foregroundStyle(Color.secondaryText) }
            ForEach(showsAll ? series : Array(series.prefix(Self.shown))) { item in
                if let exercise = store.exercise(item.id) {
                    NavigationLink { ExerciseDetailView(store: store, exercise: exercise, language: language) } label: { row(item, name: exercise.name(language)) }
                        .accessibilityIdentifier("strength-exercise")
                } else { row(item, name: item.id) }
            }
            if !showsAll && series.count > Self.shown {
                Button(language.text("Show all \(series.count) exercises", "Ցույց տալ բոլոր \(series.count) վարժությունները")) { showsAll = true }
            }
            if !store.completed.isEmpty {
                NavigationLink(language.text("Exercise history", "Վարժությունների պատմություն")) { TrainedExercisesView(store: store, language: language) }
                    .accessibilityIdentifier("trained-exercises")
            }
        } header: {
            Text(language.text("Strength", "Ուժ"))
        } footer: {
            if !series.isEmpty { Text(language.text("Estimated one-rep maximum, from your weight and reps. A grey line is your heaviest weight, where there is too little to estimate from.",
                                                   "Մեկ կրկնության գնահատված առավելագույնը՝ ըստ քաշի և կրկնությունների։ Մոխրագույն գիծը ամենածանր քաշն է, երբ գնահատելու տվյալները քիչ են։")) }
        }
    }

    private func heaviestWeights(of id: String) -> [Double]? {
        store.exercise(id).map { ExerciseHistory.heaviestWeights(of: store.history(of: $0)) }
    }

    private func row(_ item: TrainingInsights.Strength, name: String) -> some View {
        HStack(spacing: 12) {
            ExerciseThumbnail(name: store.profile(for: item.id)?.frames.first, side: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.subheadline.weight(.semibold))
                Text(language.text("Best ", "Լավագույնը՝ ") + language.kilograms(item.best.v, digits: 1)).font(.caption).monospacedDigit().foregroundStyle(Color.secondaryText)
            }.frame(maxWidth: .infinity, alignment: .leading)
            if item.ser.count > 1 {
                Sparkline(values: item.ser.map(\.v)).frame(width: 60, height: 28)
            } else if let weights = heaviestWeights(of: item.id), weights.count > 1 {
                // Grey, because it is the weight on the bar and not an estimate.
                Sparkline(values: weights, color: .secondaryText).frame(width: 60, height: 28)
            }
        }.accessibilityElement(children: .combine)
    }
}
