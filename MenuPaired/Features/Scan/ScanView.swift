import SwiftUI
import PhotosUI
import AVFoundation

struct ScanView: View {
    @Environment(\.dismiss) private var dismiss

    @StateObject private var viewModel = ScanViewModel()
    @StateObject private var camera = CameraSession()

    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var showFoodSelection = false
    @State private var navigateToPairing = false
    @State private var foodThumbnails: [UIImage] = []
    @State private var wineThumbnails: [UIImage] = []

    // Scan line animation (0 → 1 of frame height)
    @State private var scanLineProgress: CGFloat = 0

    // Brand tokens
    private let cream     = Color(red: 0.984, green: 0.980, blue: 0.933)
    private let burgundy  = Color(red: 0.165, green: 0.000, blue: 0.008)
    private let burgundyD = Color(red: 0.290, green: 0.055, blue: 0.055)
    private let gold      = Color(red: 0.467, green: 0.353, blue: 0.098)
    private let charcoal  = Color(red: 0.106, green: 0.110, blue: 0.082)

    private var isScanningStep: Bool {
        viewModel.step == .captureFood || viewModel.step == .captureWine || viewModel.step == .selectFoodItems
    }

    private var currentMenuType: MenuType {
        viewModel.step == .captureWine ? .wine : .food
    }

    private var activeThumbnails: [UIImage] {
        currentMenuType == .food ? foodThumbnails : wineThumbnails
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // 1. Camera / gradient background
                cameraBackground

                // 2. Vignette: dark bottom 80%, clear middle, dark top 40%
                LinearGradient(
                    stops: [
                        .init(color: charcoal.opacity(0.8), location: 0),
                        .init(color: .clear,                location: 0.45),
                        .init(color: charcoal.opacity(0.4), location: 1)
                    ],
                    startPoint: .bottom,
                    endPoint: .top
                )
                .ignoresSafeArea()

                // 3. Content
                VStack(spacing: 0) {
                    masthead
                        .padding(.horizontal, 24)
                        .padding(.top, 56)

                    if isScanningStep {
                        scanningContent
                    }

                    Spacer(minLength: 32)
                }
                .ignoresSafeArea(edges: .top)

                // 4. Processing overlay
                if viewModel.isProcessing { processingOverlay }
            }
            .ignoresSafeArea()
            .navigationBarHidden(true)
            .onAppear {
                if camera.isAuthorized { camera.start() }
            }
            .onDisappear { camera.stop() }
            .onChange(of: camera.isAuthorized) { _, authorized in
                if authorized { camera.start() }
            }
            .onChange(of: camera.capturedImage) { _, image in
                guard let image else { return }
                handleCapture(image)
                camera.capturedImage = nil
            }
            .onChange(of: viewModel.step) { oldStep, step in
                if step == .selectFoodItems { showFoodSelection = true }
                if step == .ready { navigateToPairing = true }
                if step == .captureFood && oldStep != .captureFood {
                    foodThumbnails = []
                    wineThumbnails = []
                }
            }
            .onChange(of: selectedPhotos) { _, items in
                guard !items.isEmpty else { return }
                let menuType = currentMenuType
                Task {
                    var images: [UIImage] = []
                    for item in items {
                        guard let data = try? await item.loadTransferable(type: Data.self),
                              let image = UIImage(data: data) else { continue }
                        let thumb = image.preparingThumbnail(of: CGSize(width: 80, height: 80)) ?? image
                        if menuType == .food { foodThumbnails.append(thumb) }
                        else { wineThumbnails.append(thumb) }
                        images.append(image)
                    }
                    selectedPhotos = []
                    await viewModel.processPhotos(images, as: menuType)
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
            .navigationDestination(isPresented: $navigateToPairing) {
                PairingView(
                    foodItems: viewModel.effectiveFoodItems,
                    wineItems: viewModel.wineMenuLines,
                    onDone: {
                        navigateToPairing = false
                        viewModel.reset()
                    }
                )
            }
        }
    }

    // MARK: - Camera background

    @ViewBuilder
    private var cameraBackground: some View {
        if camera.isUnavailable {
            LinearGradient(
                stops: [
                    .init(color: burgundy,  location: 0),
                    .init(color: burgundyD, location: 0.5),
                    .init(color: charcoal,  location: 1)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
        } else {
            CameraPreview(session: camera.captureSession)
                .ignoresSafeArea()
        }
    }

    // MARK: - Masthead

    private var masthead: some View {
        HStack(alignment: .top) {
            Button { dismiss() } label: {
                ZStack {
                    Circle()
                        .fill(cream.opacity(0.08))
                        .frame(width: 38, height: 38)
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(cream.opacity(0.75))
                }
            }
            Spacer()
            VStack(alignment: .center, spacing: 4) {
                Text("PERFECT POUR")
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(3.5)
                    .foregroundStyle(cream.opacity(0.55))
                Rectangle()
                    .frame(width: 28, height: 1)
                    .foregroundStyle(gold)
            }
            Spacer()
            ZStack {
                Circle()
                    .fill(cream.opacity(0.08))
                    .frame(width: 38, height: 38)
                Image(systemName: "wineglass")
                    .font(.system(size: 17))
                    .foregroundStyle(cream.opacity(0.85))
            }
        }
    }

    // MARK: - Scanning content

    private var scanningContent: some View {
        VStack(spacing: 0) {
            // Step label — fixed above the frame, never moves
            Text(currentMenuType == .food ? "FOOD MENU" : "WINE MENU")
                .font(.system(size: 10, weight: .semibold))
                .tracking(3.5)
                .foregroundStyle(gold)
                .padding(.top, 24)

            // Scanner frame with gold corners + animated line
            scannerFrame
                .padding(.horizontal, 32)
                .padding(.top, 10)

            Spacer(minLength: 0)

            // Bottom section: thumbnails + continue + controls
            // Adding thumbnails grows this section downward, guidance text stays put
            VStack(spacing: 12) {
                if !activeThumbnails.isEmpty {
                    thumbnailStrip
                        .padding(.horizontal, 20)

                    Button {
                        if currentMenuType == .food { viewModel.finalizeFoodCapture() }
                        else { viewModel.finalizeWineCapture() }
                    } label: {
                        HStack(spacing: 8) {
                            Text("CONTINUE")
                                .font(.system(size: 10, weight: .semibold))
                                .tracking(2.5)
                            Image(systemName: "arrow.right")
                                .font(.system(size: 10, weight: .semibold))
                        }
                        .foregroundStyle(cream)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 12)
                        .background(
                            LinearGradient(colors: [burgundy, burgundyD],
                                           startPoint: UnitPoint(x: 0.15, y: 0),
                                           endPoint: UnitPoint(x: 0.85, y: 1))
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                    }
                    .disabled(viewModel.isProcessing)
                }

                cameraControls
                    .padding(.horizontal, 24)
            }
            .padding(.bottom, 8)
        }
    }

    // MARK: - Scanner frame

    private var scannerFrame: some View {
        Color.clear
            .aspectRatio(3/4, contentMode: .fit)
            .overlay {
                GeometryReader { geo in
                    ZStack {
                        // Faint document hint
                        Image(systemName: "doc.text")
                            .font(.system(size: 64, weight: .ultraLight))
                            .foregroundStyle(cream.opacity(0.06))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        // Animated gold scan line
                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [.clear, gold.opacity(0.6), .clear],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(height: 2)
                            .blur(radius: 1.5)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                            .offset(y: scanLineProgress * geo.size.height)

                        // Gold corner brackets
                        goldCorners(in: geo.size)
                    }
                    .onAppear {
                        withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) {
                            scanLineProgress = 1
                        }
                    }
                }
            }
    }

    private func goldCorners(in size: CGSize) -> some View {
        let arm: CGFloat = 28
        let t: CGFloat = 2
        let w = size.width
        let h = size.height
        return ZStack {
            Path { p in
                p.move(to: .init(x: 0, y: arm))
                p.addLine(to: .init(x: 0, y: 0))
                p.addLine(to: .init(x: arm, y: 0))
            }.stroke(gold, lineWidth: t)
            Path { p in
                p.move(to: .init(x: w - arm, y: 0))
                p.addLine(to: .init(x: w, y: 0))
                p.addLine(to: .init(x: w, y: arm))
            }.stroke(gold, lineWidth: t)
            Path { p in
                p.move(to: .init(x: 0, y: h - arm))
                p.addLine(to: .init(x: 0, y: h))
                p.addLine(to: .init(x: arm, y: h))
            }.stroke(gold, lineWidth: t)
            Path { p in
                p.move(to: .init(x: w - arm, y: h))
                p.addLine(to: .init(x: w, y: h))
                p.addLine(to: .init(x: w, y: h - arm))
            }.stroke(gold, lineWidth: t)
        }
    }

    // MARK: - Camera controls

    private var cameraControls: some View {
        HStack {
            // Flash toggle
            Button { camera.toggleFlash() } label: {
                Image(systemName: camera.isFlashOn ? "bolt.fill" : "bolt.slash.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(camera.isFlashOn ? Color.yellow : cream.opacity(0.7))
                    .frame(width: 52, height: 52)
                    .background(cream.opacity(0.1), in: Circle())
            }

            Spacer()

            // Shutter — standard iOS camera circle
            Button {
                if !camera.isUnavailable { camera.capturePhoto() }
            } label: {
                ZStack {
                    Circle()
                        .stroke(gold.opacity(0.5), lineWidth: 2)
                        .frame(width: 84, height: 84)
                    Circle()
                        .fill(cream)
                        .frame(width: 72, height: 72)
                    Circle()
                        .fill(Color.white)
                        .overlay(Circle().stroke(charcoal.opacity(0.08), lineWidth: 2))
                        .frame(width: 60, height: 60)
                }
            }
            .disabled(viewModel.isProcessing)

            Spacer()

            // Gallery picker
            PhotosPicker(selection: $selectedPhotos, maxSelectionCount: 10, matching: .images) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(cream.opacity(0.1))
                        .frame(width: 52, height: 52)
                    if let last = activeThumbnails.last {
                        Image(uiImage: last)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 46, height: 46)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    } else {
                        Image(systemName: "photo.on.rectangle")
                            .font(.system(size: 22))
                            .foregroundStyle(cream.opacity(0.7))
                    }
                }
            }
        }
    }

    // MARK: - Thumbnail strip

    private var thumbnailStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(activeThumbnails.indices, id: \.self) { i in
                    ZStack(alignment: .topTrailing) {
                        Image(uiImage: activeThumbnails[i])
                            .resizable()
                            .scaledToFill()
                            .frame(width: 52, height: 52)
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                        Button { discardPhoto(at: i, for: currentMenuType) } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 15))
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.white, Color.black.opacity(0.65))
                        }
                        .offset(x: 4, y: -4)
                    }
                }
            }
            .padding(.horizontal, 2)
            .padding(.top, 4)
        }
    }

    // MARK: - Processing overlay

    private var processingOverlay: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea()
            VStack(spacing: 12) {
                ProgressView().tint(cream).scaleEffect(1.3)
                Text("Reading menu…")
                    .font(.system(size: 13, weight: .semibold))
                    .tracking(1)
                    .foregroundStyle(cream)
            }
            .padding(28)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    // MARK: - Helpers

    private func handleCapture(_ image: UIImage) {
        let menuType = currentMenuType
        let thumb = image.preparingThumbnail(of: CGSize(width: 80, height: 80)) ?? image
        if menuType == .food { foodThumbnails.append(thumb) }
        else { wineThumbnails.append(thumb) }
        Task { await viewModel.processPhotos([image], as: menuType) }
    }

    private func discardPhoto(at index: Int, for menuType: MenuType) {
        viewModel.discardPhoto(at: index, for: menuType)
        if menuType == .food {
            guard index < foodThumbnails.count else { return }
            foodThumbnails.remove(at: index)
        } else {
            guard index < wineThumbnails.count else { return }
            wineThumbnails.remove(at: index)
        }
    }

}

// MARK: - Camera preview (AVFoundation)

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let v = PreviewView()
        v.previewLayer.session = session
        v.previewLayer.videoGravity = .resizeAspectFill
        return v
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}
