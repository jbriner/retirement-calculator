import SwiftUI

/// Root screen: the input form plus a "Run Simulation" action that navigates
/// to the results once a run completes.
struct ContentView: View {
    @StateObject private var viewModel = SimulationViewModel()
    @State private var showResults = false

    var body: some View {
        NavigationStack {
            ZStack {
                InputFormView(viewModel: viewModel)

                if viewModel.isRunning {
                    runningOverlay
                }
            }
            .navigationTitle("Retirement Plan")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Reset") { viewModel.reset() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                runButton
            }
            .alert("Check your inputs",
                   isPresented: Binding(
                    get: { viewModel.errorMessage != nil },
                    set: { if !$0 { viewModel.errorMessage = nil } }
                   )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .navigationDestination(isPresented: $showResults) {
                if let result = viewModel.result {
                    ResultsView(result: result)
                }
            }
            .onChange(of: viewModel.isRunning) { _, running in
                if !running && viewModel.result != nil && viewModel.errorMessage == nil {
                    showResults = true
                }
            }
        }
    }

    private var runButton: some View {
        Button {
            viewModel.runSimulation()
        } label: {
            Text("Run Simulation")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .buttonStyle(.borderedProminent)
        .disabled(viewModel.isRunning)
        .padding()
        .background(.bar)
    }

    private var runningOverlay: some View {
        VStack(spacing: 16) {
            ProgressView(value: viewModel.progress)
                .progressViewStyle(.linear)
                .frame(width: 200)
            Text("Calculating your retirement plan…")
                .font(.subheadline)
            Text(Format.percent(viewModel.progress))
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .padding(28)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .shadow(radius: 12)
    }
}

#Preview {
    ContentView()
}
