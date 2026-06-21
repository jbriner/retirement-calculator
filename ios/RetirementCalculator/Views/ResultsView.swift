import SwiftUI
import Charts

/// Displays Monte Carlo results: success probability gauge, key statistics,
/// the balance distribution, percentile breakdown, and a median trajectory.
struct ResultsView: View {
    let result: SimulationResult

    private var stats: SimulationStatistics { result.statistics }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                successCard
                statsGrid
                distributionCard
                percentileCard
                if let scenario = result.medianScenario {
                    projectionCard(scenario)
                }
            }
            .padding()
        }
        .navigationTitle("Results")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Success probability

    private var successColor: Color {
        switch stats.successProbability {
        case 0.85...: return .green
        case 0.6..<0.85: return .orange
        default: return .red
        }
    }

    private var successCard: some View {
        VStack(spacing: 8) {
            Text("Success Probability")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text(Format.percent(stats.successProbability))
                .font(.system(size: 56, weight: .bold, design: .rounded))
                .foregroundStyle(successColor)
            Text("\(stats.successfulScenarios) of \(stats.scenarios) scenarios stayed funded across \(stats.yearsAnalyzed) years")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            ProgressView(value: stats.successProbability)
                .tint(successColor)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Stats grid

    private var statsGrid: some View {
        HStack(spacing: 12) {
            statCard("Median Balance", Format.compactCurrency(stats.medianBalance), .blue)
            statCard("Average Balance", Format.compactCurrency(stats.averageBalance), .indigo)
        }
    }

    private func statCard(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.title2.bold())
                .foregroundStyle(color)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Distribution histogram

    private var distributionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Final Balance Distribution")
                .font(.headline)
            Chart(stats.distribution) { bucket in
                BarMark(
                    x: .value("Count", bucket.count),
                    y: .value("Range", bucket.range)
                )
                .foregroundStyle(.blue.gradient)
                .annotation(position: .trailing) {
                    if bucket.percentage > 0 {
                        Text("\(bucket.percentage)%")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .chartXAxis(.hidden)
            .frame(height: 220)
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Percentiles

    private var percentileCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Confidence Intervals")
                .font(.headline)
            ForEach(stats.confidenceIntervals, id: \.label) { interval in
                HStack {
                    Text("\(interval.label) percentile")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(Format.dollars(interval.value))
                        .monospacedDigit()
                }
                .font(.subheadline)
                if interval.label != stats.confidenceIntervals.last?.label {
                    Divider()
                }
            }
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: - Projection

    private func projectionCard(_ scenario: ScenarioResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Representative Trajectory")
                .font(.headline)
            Text("A scenario near the median outcome.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Chart(scenario.projections) { point in
                AreaMark(
                    x: .value("Age", point.age),
                    y: .value("Balance", point.balance)
                )
                .foregroundStyle(.blue.opacity(0.15).gradient)
                LineMark(
                    x: .value("Age", point.age),
                    y: .value("Balance", point.balance)
                )
                .foregroundStyle(.blue)
                .interpolationMethod(.monotone)
            }
            .chartYAxis {
                AxisMarks { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let balance = value.as(Double.self) {
                            Text(Format.compactCurrency(balance))
                        }
                    }
                }
            }
            .frame(height: 220)
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}
