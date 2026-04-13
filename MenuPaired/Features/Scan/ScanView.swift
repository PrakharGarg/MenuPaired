import SwiftUI
import PhotosUI

struct ScanView: View {
    @StateObject private var viewModel = ScanViewModel()
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var showFoodSelection = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                stepIndicator
                    .padding(.top, 24)

                Spacer()

                captureSection

                Spacer()

                if viewModel.step == .ready {
                    NavigationLink(destination: pairingDestination) {
                        Label("Find Pairings", systemImage: "wineglass")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.accentColor)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .padding(.horizontal)
                }

                if let error = viewModel.error {
                    Text(error)
                        .foregroundStyle(.red)
                        .font(.caption)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
            }
            .navigationTitle("MenuPaired")
            .overlay {
                if viewModel.isProcessing {
                    processingOverlay
                }
            }
            .navigationDestination(isPresented: $showFoodSelection) {
                FoodItemSelectionView(
                    items: viewModel.groupedFoodLines,
                    onConfirm: { selected in
                        viewModel.confirmFoodSelection(selected)
                        showFoodSelection = false
                    },
                    onSkip: {
                        viewModel.skipFoodSelection()
                        showFoodSelection = false
                    }
                )
            }
            .onChange(of: viewModel.step) { _, step in
                if step == .selectFoodItems {
                    showFoodSelection = true
                }
            }
            .onChange(of: selectedPhoto) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        let menuType: MenuType = viewModel.step == .captureFood ? .food : .wine
                        await viewModel.process(image: image, as: menuType)
                    }
                    selectedPhoto = nil
                }
            }
        }
    }

    // MARK: - Subviews

    private var stepIndicator: some View {
        HStack(spacing: 0) {
            stepBadge(number: 1, label: "Food Menu", isComplete: viewModel.step != .captureFood)
            Rectangle()
                .frame(height: 2)
                .foregroundStyle(viewModel.step != .captureFood ? Color.accentColor : Color.secondary.opacity(0.3))
            stepBadge(number: 2, label: "Wine Menu", isComplete: viewModel.step == .ready)
        }
        .padding(.horizontal, 32)
    }

    private func stepBadge(number: Int, label: String, isComplete: Bool) -> some View {
        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(isComplete ? Color.accentColor : Color.secondary.opacity(0.2))
                    .frame(width: 32, height: 32)
                if isComplete {
                    Image(systemName: "checkmark")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                } else {
                    Text("\(number)")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                }
            }
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var captureSection: some View {
        switch viewModel.step {
        case .captureFood, .selectFoodItems:
            pickerCard(
                title: "Photograph Food Menu",
                subtitle: "Point your camera at the food menu or select a photo",
                icon: "fork.knife",
                menuType: .food
            )
        case .captureWine:
            pickerCard(
                title: "Photograph Wine Menu",
                subtitle: "Now capture the wine or drinks menu",
                icon: "wineglass",
                menuType: .wine
            )
        case .ready:
            VStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(.green)
                Text("Both menus scanned!")
                    .font(.title3.bold())
                let foodCount = viewModel.effectiveFoodItems.count
                Text("\(foodCount) food item\(foodCount == 1 ? "" : "s") · \(viewModel.wineMenuLines.count) wine items")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button("Start Over") { viewModel.reset() }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            }
        }
    }

    private func pickerCard(title: String, subtitle: String, icon: String, menuType: MenuType) -> some View {
        PhotosPicker(selection: $selectedPhoto, matching: .images) {
            VStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 48))
                    .foregroundStyle(Color.accentColor)
                Text(title)
                    .font(.title3.bold())
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Text("Tap to select photo")
                    .font(.caption.bold())
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                    .background(Color.accentColor.opacity(0.12))
                    .foregroundStyle(Color.accentColor)
                    .clipShape(Capsule())
            }
            .frame(maxWidth: .infinity)
            .padding(32)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .padding(.horizontal)
        }
    }

    private var processingOverlay: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack(spacing: 12) {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.4)
                Text("Reading menu…")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
            }
            .padding(28)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private var pairingDestination: some View {
        PairingView(
            foodItems: viewModel.effectiveFoodItems,
            wineItems: viewModel.wineMenuLines,
            onDone: { viewModel.reset() }
        )
    }
}
