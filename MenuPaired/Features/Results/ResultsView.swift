import SwiftUI

struct ResultsView: View {
    let pairings: [PairingResult]
    let tagline: String
    let onDone: () -> Void

    private let cream            = Color(red: 0.984, green: 0.980, blue: 0.933)
    private let burgundy         = Color(red: 0.165, green: 0.000, blue: 0.008)
    private let burgundyD        = Color(red: 0.290, green: 0.055, blue: 0.055)
    private let gold             = Color(red: 0.467, green: 0.353, blue: 0.098)
    private let onSurfaceVariant = Color(red: 0.329, green: 0.263, blue: 0.255)

    var body: some View {
        ZStack {
            cream.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    pageHeader
                        .padding(.horizontal, 24)
                        .padding(.top, 24)
                        .padding(.bottom, 40)

                    VStack(spacing: 20) {
                        ForEach(pairings) { pairing in
                            PairingCardView(pairing: pairing)
                                .padding(.horizontal, 16)
                        }
                    }

                    footer
                        .padding(.horizontal, 24)
                        .padding(.top, 48)
                        .padding(.bottom, 80)
                }
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: onDone) {
                    Text("DONE")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(1.5)
                        .foregroundStyle(gold)
                }
            }
        }
    }

    // MARK: - Page header

    private var pageHeader: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("CURATED PAIRINGS")
                .font(.system(size: 10, weight: .bold))
                .tracking(2.5)
                .foregroundStyle(gold)

            Text("Your Tasting Menu")
                .font(.system(size: 38, weight: .regular, design: .serif))
                .foregroundStyle(burgundy)

            // Italic pull-quote with left rule — matches mockup's border-l-2
            HStack(alignment: .top, spacing: 0) {
                Rectangle()
                    .fill(onSurfaceVariant.opacity(0.3))
                    .frame(width: 2)
                Text(tagline.isEmpty ? "A bespoke selection crafted for your evening." : tagline)
                    .font(.system(size: 14, weight: .light))
                    .italic()
                    .foregroundStyle(onSurfaceVariant)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 12)
            }
        }
    }

    // MARK: - Footer

    private var footer: some View {
        Button(action: onDone) {
            Text("START OVER")
                .font(.system(size: 11, weight: .bold))
                .tracking(2.5)
                .foregroundStyle(cream)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .background(burgundyD)
                .clipShape(RoundedRectangle(cornerRadius: 2))
        }
    }
}
