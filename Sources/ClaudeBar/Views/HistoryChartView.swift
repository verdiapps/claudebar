import SwiftUI
import Charts

struct HistoryChartView: View {
    var history: HistoryStore

    @State private var scope: Scope = .day

    enum Scope: String, CaseIterable, Identifiable {
        case day = "24 h"
        case week = "7 days"
        var id: String { rawValue }
    }

    private var buckets: [(date: Date, value: Double)] {
        scope == .day ? history.hourlyBuckets() : history.dailyBuckets()
    }

    var body: some View {
        let data = buckets
        if data.count >= 2 {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("History")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Picker("", selection: $scope) {
                        ForEach(Scope.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .controlSize(.mini)
                    .fixedSize()
                }
                Chart(data, id: \.date) { bucket in
                    BarMark(
                        x: .value("Time", bucket.date, unit: scope == .day ? .hour : .day),
                        y: .value("Usage", bucket.value)
                    )
                    .foregroundStyle(Color.accentColor.gradient)
                    .cornerRadius(2)
                }
                .chartYScale(domain: 0...100)
                .chartYAxis {
                    AxisMarks(values: [0, 50, 100]) {
                        AxisGridLine()
                        AxisValueLabel(format: Decimal.FormatStyle.Percent.percent.scale(1))
                            .font(.system(size: 8))
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) {
                        AxisValueLabel(format: scope == .day
                            ? .dateTime.hour()
                            : .dateTime.weekday(.abbreviated))
                            .font(.system(size: 8))
                    }
                }
                .frame(height: 64)
            }
        }
    }
}
