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
                LoadingScreen(foodCount: foodItems.count, wineCount: wineItems.count)
            } else if let error = viewModel.error {
                ErrorScreen(message: error) {
                    Task { await viewModel.fetchPairings(foodItems: foodItems, wineItems: wineItems) }
                }
            } else if !viewModel.pairings.isEmpty {
                ResultsView(pairings: viewModel.pairings, tagline: viewModel.tagline, onDone: {
                    onDone()
                    dismiss()
                })
            }
        }
        // Hide the system nav bar only while loading/error; ResultsView manages its own
        .navigationBarHidden(viewModel.isLoading || viewModel.error != nil)
        .task {
            await viewModel.fetchPairings(foodItems: foodItems, wineItems: wineItems)
        }
    }
}

// MARK: - Loading screen

private struct LoadingScreen: View {
    let foodCount: Int
    let wineCount: Int

    private let cream      = Color(red: 0.984, green: 0.980, blue: 0.933)
    private let burgundy   = Color(red: 0.165, green: 0.000, blue: 0.008)
    private let burgundyD  = Color(red: 0.290, green: 0.055, blue: 0.055)
    private let gold       = Color(red: 0.467, green: 0.353, blue: 0.098)
    private let charcoal   = Color(red: 0.106, green: 0.110, blue: 0.082)
    private let surfaceLow = Color(red: 0.961, green: 0.957, blue: 0.910) // #f5f4e8

    @State private var spinAngle: Double = 0

    var body: some View {
        ZStack(alignment: .topTrailing) {
            cream.ignoresSafeArea()

            // Background watermark — "Vintage" at 3% opacity, offset right
            Text("Vintage")
                .font(.system(size: 160, weight: .light, design: .serif))
                .italic()
                .foregroundStyle(charcoal.opacity(0.03))
                .offset(x: 60, y: 100)
                .allowsHitTesting(false)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    masthead
                        .padding(.horizontal, 24)
                        .padding(.top, 56)

                    // Headline + rule
                    VStack(spacing: 10) {
                        Text("Finding Pairings")
                            .font(.system(size: 38, weight: .regular, design: .serif))
                            .foregroundStyle(burgundy)
                            .tracking(-0.5)
                        Rectangle()
                            .fill(gold.opacity(0.35))
                            .frame(width: 48, height: 1)
                    }
                    .padding(.top, 44)

                    // Spinner
                    ZStack {
                        Circle()
                            .stroke(burgundyD.opacity(0.1), lineWidth: 1)
                            .frame(width: 128, height: 128)
                        Circle()
                            .trim(from: 0, to: 0.75)
                            .stroke(burgundyD,
                                    style: StrokeStyle(lineWidth: 2, lineCap: .round))
                            .frame(width: 80, height: 80)
                            .rotationEffect(.degrees(spinAngle))
                        Image(systemName: "wineglass")
                            .font(.system(size: 26))
                            .foregroundStyle(burgundyD)
                    }
                    .padding(.top, 44)
                    .onAppear {
                        withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                            spinAngle = 360
                        }
                    }

                    // Descriptive text
                    VStack(spacing: 10) {
                        Text("Analyzing menus...")
                            .font(.system(size: 20, weight: .medium))
                            .foregroundStyle(charcoal)
                        Text("OUR SOMMELIER IS FINDING THE\nBEST PAIRINGS")
                            .font(.system(size: 10, weight: .semibold))
                            .tracking(2)
                            .foregroundStyle(charcoal.opacity(0.45))
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 28)

                    // Info cards
                    HStack(spacing: 14) {
                        infoCard(icon: "fork.knife",
                                 label: "DISHES",
                                 value: "\(foodCount) selected")
                        infoCard(icon: "wineglass",
                                 label: "WINES",
                                 value: "\(wineCount) available")
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 44)
                    .padding(.bottom, 48)
                }
            }
        }
    }

    private var masthead: some View {
        HStack {
            Spacer().frame(width: 38)
            Spacer()
            VStack(spacing: 4) {
                Text("PERFECT POUR")
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(3.5)
                    .foregroundStyle(charcoal.opacity(0.4))
                Rectangle()
                    .frame(width: 28, height: 1)
                    .foregroundStyle(gold)
            }
            Spacer()
            Spacer().frame(width: 38)
        }
    }

    private func infoCard(icon: String, label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(gold)
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .tracking(3.5)
                .foregroundStyle(gold)
            Text(value)
                .font(.system(size: 17, weight: .regular, design: .serif))
                .italic()
                .foregroundStyle(burgundy)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(surfaceLow)
        .clipShape(RoundedRectangle(cornerRadius: 4))
    }
}

// MARK: - Error screen

private struct ErrorScreen: View {
    let message: String
    let onRetry: () -> Void

    private let cream     = Color(red: 0.984, green: 0.980, blue: 0.933)
    private let burgundy  = Color(red: 0.165, green: 0.000, blue: 0.008)
    private let burgundyD = Color(red: 0.290, green: 0.055, blue: 0.055)
    private let gold      = Color(red: 0.467, green: 0.353, blue: 0.098)
    private let charcoal  = Color(red: 0.106, green: 0.110, blue: 0.082)

    var body: some View {
        ZStack {
            cream.ignoresSafeArea()
            VStack(spacing: 20) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 44, weight: .ultraLight))
                    .foregroundStyle(gold)
                Text("Something went wrong")
                    .font(.system(size: 28, weight: .light, design: .serif))
                    .italic()
                    .foregroundStyle(burgundy)
                Text(message)
                    .font(.system(size: 14))
                    .foregroundStyle(charcoal.opacity(0.5))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                Button(action: onRetry) {
                    HStack(spacing: 8) {
                        Text("TRY AGAIN")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(2.5)
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(cream)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 14)
                    .background(
                        LinearGradient(colors: [burgundy, burgundyD],
                                       startPoint: UnitPoint(x: 0.15, y: 0),
                                       endPoint: UnitPoint(x: 0.85, y: 1))
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 3))
                }
                .padding(.top, 8)
            }
            .padding()
        }
    }
}
