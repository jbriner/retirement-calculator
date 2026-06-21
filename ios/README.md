# Retirement Calculator — iOS

A native **SwiftUI** iOS app that runs the same Monte Carlo retirement
simulation as the web calculator in this repo. The simulation engine is a
direct Swift port of [`workers/monteCarloWorker.js`](../workers/monteCarloWorker.js),
so results are directly comparable.

## Features

- **Input form** for demographics, savings, market assumptions, and
  retirement spending, with a risk-tolerance preset (conservative / moderate /
  aggressive) that drives expected return and volatility.
- **Monte Carlo engine** (`MonteCarloSimulator`) running up to 10,000 scenarios
  off the main thread, with live progress.
- **Results dashboard** built with **Swift Charts**:
  - Success probability with a color-coded confidence indicator.
  - Median and average final balances.
  - Final-balance distribution histogram.
  - Percentile / confidence-interval breakdown.
  - A representative median trajectory over time.
- **Unit tests** covering the simulation engine and input validation.

## Requirements

- Xcode 16 or later
- iOS 17.0+ deployment target (uses Swift Charts and the two-parameter
  `onChange`)

## Build & Run

```sh
open ios/RetirementCalculator.xcodeproj
```

Select the **RetirementCalculator** scheme and run on a simulator or device
(⌘R). Run the tests with ⌘U.

> This Xcode project uses file-system-synchronized groups, so any Swift file
> added under `RetirementCalculator/` is picked up automatically — no need to
> edit the project file.

## Project layout

```
ios/
├── RetirementCalculator.xcodeproj
└── RetirementCalculator/
    ├── RetirementCalculatorApp.swift   App entry point
    ├── Models/                         Inputs + result types
    ├── Services/                       MonteCarloSimulator + view model
    ├── Views/                          ContentView, form, results, formatting
    └── Assets.xcassets
└── RetirementCalculatorTests/          XCTest unit tests
```

## Note on parity with the web app

The web calculator has additional onboarding/expense-planning sections; this
first iOS version focuses on the core projection engine and its key inputs.
Risk-tolerance return mapping (conservative 5.5%, moderate 7%, aggressive 9%)
matches the web app; volatility defaults are reasonable per-preset values.
