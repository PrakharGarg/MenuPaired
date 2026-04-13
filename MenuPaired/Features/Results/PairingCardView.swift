import SwiftUI

struct PairingCardView: View {
    let pairing: PairingResult

    // MARK: – Brand tokens
    private let cream        = Color(red: 0.984, green: 0.980, blue: 0.933)   // #fbfaee
    private let burgundy     = Color(red: 0.165, green: 0.004, blue: 0.008)   // #2a0002
    private let burgundyD    = Color(red: 0.290, green: 0.055, blue: 0.055)   // #4a0e0e
    private let gold         = Color(red: 0.467, green: 0.353, blue: 0.098)   // #775a19
    private let charcoal     = Color(red: 0.106, green: 0.110, blue: 0.082)   // #1b1c15
    private let surfaceLow   = Color(red: 0.961, green: 0.957, blue: 0.910)   // #f5f4e8
    private let onSurfaceVar = Color(red: 0.329, green: 0.263, blue: 0.255)   // #544341
    private let outlineVar   = Color(red: 0.855, green: 0.757, blue: 0.749)   // #dac1bf
    private let surfaceHigh  = Color(red: 0.894, green: 0.890, blue: 0.843)   // #e4e3d7

    // MARK: – Parsed dish parts
    private var dishName: String {
        let raw = pairing.dish.components(separatedBy: " — ").first ?? pairing.dish
        if let r = raw.range(of: "\\s*[•€$]\\s*\\d+", options: .regularExpression) {
            return String(raw[raw.startIndex..<r.lowerBound])
        }
        return raw
    }

    private var dishDescription: String? {
        let parts = pairing.dish.components(separatedBy: " — ")
        return parts.count > 1 ? parts[1] : nil
    }

    // MARK: – Course badge label (from flow pick's dinnerCourse, omitted for "Any Course")
    private var courseBadge: String? {
        guard let course = pairing.recommendations.first(where: { $0.isFlowPick })?.dinnerCourse,
              course != "Any Course" else { return nil }
        return course
    }

    // MARK: – Body
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // ── Card header ──────────────────────────────────────────────
            VStack(alignment: .leading, spacing: 8) {
                // Course badge
                if let badge = courseBadge {
                    Text(badge.uppercased())
                        .font(.system(size: 8, weight: .bold))
                        .tracking(2)
                        .foregroundStyle(cream)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(burgundyD)
                }

                // Dish name
                Text(dishName)
                    .font(.custom("NewYorkSmall-Regular", size: 26))
                    .foregroundStyle(burgundy)
                    .fixedSize(horizontal: false, vertical: true)

                // Description
                if let desc = dishDescription {
                    Text(desc)
                        .font(.system(size: 12))
                        .italic()
                        .foregroundStyle(onSurfaceVar)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 16)

            // Ghost rule
            Rectangle()
                .fill(outlineVar.opacity(0.3))
                .frame(height: 1)
                .padding(.horizontal, 20)

            // ── Wine recommendations ─────────────────────────────────────
            VStack(alignment: .leading, spacing: 24) {
                ForEach(pairing.recommendations) { rec in
                    wineRow(rec)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 20)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(surfaceLow)
        .clipShape(RoundedRectangle(cornerRadius: 4))
    }

    // MARK: – Wine row
    @ViewBuilder
    private func wineRow(_ rec: WineRecommendation) -> some View {
        HStack(alignment: .top, spacing: 0) {
            // 2pt left border — gold for flow pick, clear for others
            Rectangle()
                .fill(rec.isFlowPick ? gold : Color.clear)
                .frame(width: 2)
                .padding(.trailing, 14)

            VStack(alignment: .leading, spacing: 8) {
                // Row label line
                HStack(alignment: .center, spacing: 6) {
                    if rec.isFlowPick {
                        Image(systemName: "star.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(gold)
                        Text("SOMMELIER'S CHOICE")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.5)
                            .foregroundStyle(gold)
                    } else {
                        Text("ALTERNATIVE PAIRING")
                            .font(.system(size: 10, weight: .medium))
                            .tracking(1.5)
                            .foregroundStyle(onSurfaceVar)
                    }

                    Spacer()

                    if rec.isFlowPick && rec.dinnerCourse != "Any Course" {
                        Text(rec.dinnerCourse.uppercased())
                            .font(.system(size: 9))
                            .tracking(1)
                            .foregroundStyle(onSurfaceVar)
                    }
                }

                // Wine name
                Text(rec.name)
                    .font(.custom("NewYorkSmall-Regular", size: 19))
                    .foregroundStyle(burgundy)
                    .fixedSize(horizontal: false, vertical: true)

                // Reason (quoted)
                Text("\u{201C}\(rec.reason)\u{201D}")
                    .font(.system(size: 13))
                    .italic()
                    .foregroundStyle(onSurfaceVar)
                    .fixedSize(horizontal: false, vertical: true)

                // Tasting chips (if any meaningful metadata available)
            }
        }
        .opacity(rec.isFlowPick ? 1.0 : 0.85)
    }
}
