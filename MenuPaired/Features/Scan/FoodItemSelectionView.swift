import SwiftUI

struct FoodItemSelectionView: View {
    let items: [String]
    let onConfirm: ([String]) -> Void
    let onSkip: () -> Void

    @State private var selected: Set<String> = []

    // Brand tokens
    private let cream            = Color(red: 0.984, green: 0.980, blue: 0.933)
    private let burgundy         = Color(red: 0.165, green: 0.000, blue: 0.008)
    private let burgundyD        = Color(red: 0.290, green: 0.055, blue: 0.055)
    private let gold             = Color(red: 0.467, green: 0.353, blue: 0.098)
    private let charcoal         = Color(red: 0.106, green: 0.110, blue: 0.082)
    private let onSurfaceVariant = Color(red: 0.329, green: 0.263, blue: 0.255) // #544341
    private let outlineVariant   = Color(red: 0.855, green: 0.757, blue: 0.749) // #dac1bf

    var body: some View {
        ZStack(alignment: .bottom) {
            cream.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    pageHeader
                        .padding(.horizontal, 24)
                        .padding(.top, 28)
                        .padding(.bottom, 36)

                    sectionHeader
                        .padding(.horizontal, 24)
                        .padding(.bottom, 24)

                    VStack(spacing: 28) {
                        ForEach(items, id: \.self) { item in
                            itemRow(for: item)
                                .padding(.horizontal, 24)
                        }
                    }
                    .padding(.top, 4)

                    // Space for fixed bottom bar
                    Color.clear.frame(height: 140)
                }
            }

            bottomActionBar
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(selected.count == items.count ? "Clear" : "All") {
                    if selected.count == items.count { selected.removeAll() }
                    else { selected = Set(items) }
                }
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.5)
                .foregroundStyle(gold)
            }
        }
    }

    // MARK: - Page header

    private var pageHeader: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("CURATED SELECTION")
                .font(.system(size: 10, weight: .bold))
                .tracking(2.5)
                .foregroundStyle(gold)

            // "What are you" bold + "having?" italic — two separate Text views in a VStack
            // to match the mockup's line break
            VStack(alignment: .leading, spacing: 0) {
                Text("What are you")
                    .font(.system(size: 44, weight: .bold, design: .serif))
                    .foregroundStyle(burgundy)
                    .lineSpacing(0)
                Text("having?")
                    .font(.system(size: 44, weight: .regular, design: .serif))
                    .italic()
                    .foregroundStyle(burgundy)
            }

            Text("Select the dishes you plan on having. We will recommend wines to bring the meal together.")
                .font(.system(size: 14, weight: .light))
                .foregroundStyle(onSurfaceVariant)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Section header

    private var sectionHeader: some View {
        HStack(alignment: .bottom) {
            Text("Menu Items")
                .font(.system(size: 22, weight: .regular, design: .serif))
                .italic()
                .foregroundStyle(burgundy)
            Spacer()
            Text("SELECT TO PAIR")
                .font(.system(size: 9, weight: .semibold))
                .tracking(2.5)
                .foregroundStyle(charcoal.opacity(0.4))
        }
        .padding(.bottom, 10)
        .overlay(alignment: .bottom) {
            // Ghost border per design spec §4 — 10% opacity whisper line
            Rectangle()
                .fill(charcoal.opacity(0.1))
                .frame(height: 1)
        }
    }

    // MARK: - Item row

    private func itemRow(for item: String) -> some View {
        let parsed = parseItem(item)
        let isSelected = selected.contains(item)

        return Button {
            if isSelected { selected.remove(item) } else { selected.insert(item) }
        } label: {
            ZStack {
                // Checked state: faint burgundy highlight behind the row
                if isSelected {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(burgundyD.opacity(0.05))
                        .padding(.horizontal, -16)
                        .padding(.vertical, -10)
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        Text(parsed.name)
                            .font(.system(size: 19, weight: .regular, design: .serif))
                            .foregroundStyle(charcoal)
                        Spacer(minLength: 8)
                        if let price = parsed.price {
                            Text(price)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(gold)
                        }
                        checkboxView(isSelected: isSelected)
                            .padding(.leading, 14)
                    }

                    if let desc = parsed.description {
                        Text(desc)
                            .font(.system(size: 13, weight: .light))
                            .foregroundStyle(onSurfaceVariant)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.trailing, 40)
                    }
                }
                // Checked items shift slightly right — matches mockup's translate-x-1
                .offset(x: isSelected ? 4 : 0)
                .animation(.easeOut(duration: 0.15), value: isSelected)
            }
        }
        .buttonStyle(.plain)
    }

    private func checkboxView(isSelected: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 2)
                .fill(isSelected ? burgundyD : Color.clear)
                .overlay(
                    RoundedRectangle(cornerRadius: 2)
                        .stroke(isSelected ? burgundyD : outlineVariant, lineWidth: 1)
                )
                .frame(width: 22, height: 22)
            if isSelected {
                Image(systemName: "checkmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(cream)
            }
        }
    }

    // MARK: - Bottom action bar

    private var bottomActionBar: some View {
        VStack(spacing: 0) {
            // Gradient fade from transparent → cream
            LinearGradient(colors: [.clear, cream], startPoint: .top, endPoint: .bottom)
                .frame(height: 40)
                .allowsHitTesting(false)

            VStack(spacing: 12) {
                Button {
                    selected.isEmpty ? onSkip() : onConfirm(Array(selected))
                } label: {
                    HStack(spacing: 10) {
                        Text("FIND THE PERFECT PAIRINGS")
                            .font(.system(size: 11, weight: .bold))
                            .tracking(2.5)
                        Image(systemName: "wineglass")
                            .font(.system(size: 12))
                    }
                    .foregroundStyle(cream)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                    .background(burgundyD)
                    .clipShape(RoundedRectangle(cornerRadius: 2))
                }

                if !selected.isEmpty {
                    Button("Use all \(items.count) items instead", action: onSkip)
                        .font(.system(size: 11, weight: .light))
                        .foregroundStyle(charcoal.opacity(0.35))
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 36)
            .background(cream)
        }
    }

    // MARK: - Item parsing

    private struct ParsedMenuItem {
        let name: String
        let price: String?
        let description: String?
    }

    private func parseItem(_ raw: String) -> ParsedMenuItem {
        let parts = raw.components(separatedBy: " — ")
        let namePart = parts[0]
        let description = parts.count > 1 ? parts[1] : nil

        var name = namePart
        var price: String? = nil

        // \u2022 = bullet •; matches "• 24", "€24", "$24" at end of the name string
        let pattern = "\\s*[\u{2022}€$]\\s*(\\d+(?:[.,]\\d+)?)\\s*$"
        if let regex = try? NSRegularExpression(pattern: pattern),
           let match = regex.firstMatch(in: namePart,
                                        range: NSRange(namePart.startIndex..., in: namePart)) {
            if let priceRange = Range(match.range(at: 1), in: namePart) {
                price = String(namePart[priceRange])
            }
            if let fullRange = Range(match.range(at: 0), in: namePart) {
                name = String(namePart[..<fullRange.lowerBound])
                    .trimmingCharacters(in: .whitespaces)
            }
        }

        return ParsedMenuItem(name: name, price: price, description: description)
    }
}
