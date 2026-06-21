import Foundation
import Combine

/// Drives the calculator UI: holds the inputs, runs the simulation off the
/// main thread, and publishes progress and results back to the views.
@MainActor
final class SimulationViewModel: ObservableObject {
    @Published var inputs = RetirementInputs()
    @Published private(set) var result: SimulationResult?
    @Published private(set) var isRunning = false
    @Published private(set) var progress: Double = 0
    @Published var errorMessage: String?

    private let simulator = MonteCarloSimulator()

    /// Kick off a simulation. Validation failures surface via `errorMessage`.
    func runSimulation() {
        if let error = inputs.validationError {
            errorMessage = error
            return
        }
        errorMessage = nil
        isRunning = true
        progress = 0

        let params = inputs
        Task.detached(priority: .userInitiated) { [simulator] in
            let result = simulator.run(params) { p in
                Task { @MainActor in self.progress = p }
            }
            await MainActor.run {
                self.result = result
                self.isRunning = false
                self.progress = 1
            }
        }
    }

    func applyRisk(_ tolerance: RiskTolerance) {
        inputs.apply(tolerance)
    }

    func reset() {
        inputs = RetirementInputs()
        result = nil
        errorMessage = nil
    }
}
