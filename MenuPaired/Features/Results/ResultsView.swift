import SwiftUI

struct ResultsView: View {
    let pairings: [PairingResult]
    let onDone: () -> Void

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(pairings) { pairing in
                    PairingCardView(pairing: pairing)
                }
            }
            .padding()
        }
        .navigationTitle("Pairings")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done", action: onDone)
            }
        }
    }
}
