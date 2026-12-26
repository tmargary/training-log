import Charts
import SwiftUI
import TrainingCore

/// Line chart for one measured value, read by VoiceOver as a single summary.
struct TrendChart: View {
    let title: String
    let points: [MetricPoint]
    let language: TrainingLanguage

    private var values: [Double] { points.map(\.value) }
    private var padding: Double { max(0.5, ((values.max() ?? 0) - (values.min() ?? 0)) * 0.2) }
    private var floor: Double { (values.min() ?? 0) - padding }
    private var ceiling: Double { (values.max() ?? 1) + padding }

    var body: some View {
        Chart(Array(points.enumerated()), id: \.offset) { _, point in
            let date = MetricService.date(point.day) ?? .distantPast
            AreaMark(x: .value("Date", date), yStart: .value(title, floor), yEnd: .value(title, point.value))
                .interpolationMethod(.monotone)
                .foregroundStyle(LinearGradient(colors: [.mint.opacity(0.35), .mint.opacity(0)], startPoint: .top, endPoint: .bottom))
            LineMark(x: .value("Date", date), y: .value(title, point.value))
                .interpolationMethod(.monotone).lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round)).foregroundStyle(.mint)
            PointMark(x: .value("Date", date), y: .value(title, point.value)).symbolSize(24).foregroundStyle(.mint)
        }
        .chartYScale(domain: floor...max(floor + 1, ceiling)).chartXScale(range: .plotDimension(padding: 6))
        .frame(height: 130)
        .chartSummary(title, values: values, language: language)
    }
}

extension View {
    /// Reads a chart as one element: its name and how the value moved from first to last entry.
    func chartSummary(_ title: String, values: [Double], language: TrainingLanguage) -> some View {
        let ends = [values.first, values.last].compactMap { $0.map { language.number($0, digits: 1) } }
        return accessibilityElement(children: .ignore)
            .accessibilityLabel(title)
            .accessibilityValue(ends.joined(separator: " → "))
    }
}

/// The shape of a trend without axes, for rows. The row itself says the numbers.
struct Sparkline: View {
    let values: [Double]
    /// Another colour than the usual one says that the line shows something else.
    var color: Color?

    var body: some View {
        let low = values.min() ?? 0, high = values.max() ?? 0
        Chart(Array(values.enumerated()), id: \.offset) { index, value in
            LineMark(x: .value("", index), y: .value("", value))
                .interpolationMethod(.monotone).lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)).foregroundStyle(color ?? .mint)
            if index == values.count - 1 { PointMark(x: .value("", index), y: .value("", value)).symbolSize(22).foregroundStyle(color ?? .brand) }
        }
        .chartXAxis(.hidden).chartYAxis(.hidden).chartLegend(.hidden)
        .chartXScale(range: .plotDimension(padding: 4))
        .chartYScale(domain: low...max(low + 0.5, high), range: .plotDimension(padding: 4))
        .accessibilityHidden(true)
    }
}
