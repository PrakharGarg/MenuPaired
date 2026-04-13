import SwiftUI

struct PairingView: View {
    let foodItems: [String]
    let wineItems: [String]
    let onDone: () -> Void

    @StateObject private var viewModel = PairingViewModel()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            if viewModel.isLoading {
                loadingView
            } else if let error = viewModel.error {
                errorView(message: error)
            } else if !viewModel.pairings.isEmpty {
                ResultsView(pairings: viewModel.pairings, onDone: {
                    onDone()
                    dismiss()
                })
            }
        }
        .navigationBarBackButtonHidden(viewModel.isLoading)
        .task {
            await viewModel.fetchPairings(foodItems: foodItems, wineItems: wineItems)
        }
    }

    private var loadingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.6)
            Text("Analyzing menus…")
                .font(.title3.bold())
            Text("Our sommelier is finding the best pairings")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .navigationTitle("Finding Pairings")
    }

    private func errorView(message: String) -> some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundStyle(.orange)
            Text("Something went wrong")
                .font(.title3.bold())
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Try Again") {
                Task {
                    await viewModel.fetchPairings(foodItems: foodItems, wineItems: wineItems)
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .navigationTitle("Error")
    }
}
