import SwiftUI

/// The retirement-plan input form. Bound directly to the view model's `inputs`.
struct InputFormView: View {
    @ObservedObject var viewModel: SimulationViewModel

    var body: some View {
        Form {
            Section("Demographics") {
                stepperRow("Current age", value: $viewModel.inputs.currentAge, range: 18...90)
                stepperRow("Retirement age", value: $viewModel.inputs.retirementAge, range: 30...90)
                stepperRow("Life expectancy", value: $viewModel.inputs.lifeExpectancy, range: 50...110)
            }

            Section("Savings") {
                currencyRow("Current assets", value: $viewModel.inputs.currentAssets)
                currencyRow("Annual contribution", value: $viewModel.inputs.annualContribution)
            }

            Section("Market Assumptions") {
                Picker("Risk tolerance", selection: Binding(
                    get: { viewModel.inputs.riskTolerance },
                    set: { viewModel.applyRisk($0) }
                )) {
                    ForEach(RiskTolerance.allCases) { tolerance in
                        Text(tolerance.label).tag(tolerance)
                    }
                }
                .pickerStyle(.segmented)

                percentRow("Expected return", value: $viewModel.inputs.expectedReturn, range: 0...15)
                percentRow("Volatility", value: $viewModel.inputs.volatility, range: 0...40)
                percentRow("Expected inflation", value: $viewModel.inputs.expectedInflation, range: 0...10)
            }

            Section("Retirement Spending (annual)") {
                currencyRow("Desired income", value: $viewModel.inputs.retirementIncome)
                currencyRow("Social Security", value: $viewModel.inputs.socialSecurityBenefit)
                currencyRow("Healthcare costs", value: $viewModel.inputs.healthcareCosts)
            }

            Section("Simulation") {
                Picker("Scenarios", selection: $viewModel.inputs.numScenarios) {
                    Text("500").tag(500)
                    Text("1,000").tag(1_000)
                    Text("5,000").tag(5_000)
                    Text("10,000").tag(10_000)
                }
            }
        }
    }

    // MARK: - Rows

    private func stepperRow(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        Stepper(value: value, in: range, step: 1) {
            HStack {
                Text(title)
                Spacer()
                Text("\(Int(value.wrappedValue))")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
    }

    private func currencyRow(_ title: String, value: Binding<Double>) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField(title, value: value, formatter: Format.currency)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 140)
        }
    }

    private func percentRow(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading) {
            HStack {
                Text(title)
                Spacer()
                Text(String(format: "%.1f%%", value.wrappedValue))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Slider(value: value, in: range, step: 0.5)
        }
    }
}
