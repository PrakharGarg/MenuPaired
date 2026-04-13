import SwiftUI

struct PairingCardView: View {
    let pairing: PairingResult

    /// Split "Carpaccio Gallego • 25 — five year vintage cured beef..." into
    /// a clean display name and an optional description.
    private var dishName: String {
        let raw = pairing.dish.components(separatedBy: " — ").first ?? pairing.dish
        // Strip trailing price ("• 25", "€25", etc.)
        if let dotRange = raw.range(of: #"\s*[•€$]\s*\d+"#, options: .regularExpression) {
            return String(raw[raw.startIndex..<dotRange.lowerBound])
        }
        return raw
    }

    private var dishDescription: String? {
        let parts = pairing.dish.components(separatedBy: " — ")
        return parts.count > 1 ? parts[1] : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Dish header
            VStack(alignment: .leading, spacing: 2) {
                Text(dishName)
                    .font(.headline)
                    .foregroundStyle(.primary)
                if let desc = dishDescription {
                    Text(desc)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Divider()

            ForEach(pairing.recommendations) { rec in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .center, spacing: 8) {
                        Label(rec.name, systemImage: "wineglass.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(Color.accentColor)
                        Spacer()
                        if rec.isFlowPick {
                            Text(rec.dinnerCourse)
                                .font(.caption2.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(dinnerCourseColor(rec.dinnerCourse).opacity(0.15))
                                .foregroundStyle(dinnerCourseColor(rec.dinnerCourse))
                                .clipShape(Capsule())
                        }
                    }
                    Text(rec.reason)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func dinnerCourseColor(_ course: String) -> Color {
        switch course {
        case "Aperitif":       return .mint
        case "First Course":   return .teal
        case "Second Course":  return .cyan
        case "Main Course":    return .indigo
        case "Cheese Course":  return .orange
        case "Dessert":        return .pink
        default:               return .secondary
        }
    }
}
