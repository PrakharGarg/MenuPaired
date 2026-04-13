import SwiftUI

struct FoodItemSelectionView: View {
    let items: [String]
    let onConfirm: ([String]) -> Void
    let onSkip: () -> Void

    @State private var selected: Set<String> = []

    var body: some View {
        VStack(spacing: 0) {
            List(items, id: \.self) { item in
                Button {
                    if selected.contains(item) {
                        selected.remove(item)
                    } else {
                        selected.insert(item)
                    }
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: selected.contains(item) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(selected.contains(item) ? Color.accentColor : .secondary)
                            .font(.title3)
                            .padding(.top, 2)

                        VStack(alignment: .leading, spacing: 2) {
                            let parts = item.components(separatedBy: " — ")
                            Text(parts[0])
                                .font(.subheadline.bold())
                                .foregroundStyle(.primary)
                            if parts.count > 1 {
                                Text(parts[1])
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
            }

            Divider()

            VStack(spacing: 12) {
                Button {
                    onConfirm(Array(selected))
                } label: {
                    Text(selected.isEmpty ? "Select items above" : "Continue with \(selected.count) item\(selected.count == 1 ? "" : "s")")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(selected.isEmpty ? Color.secondary.opacity(0.3) : Color.accentColor)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .disabled(selected.isEmpty)

                Button("Skip — use all \(items.count) items", action: onSkip)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
        .navigationTitle("What are you having?")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(selected.count == items.count ? "Clear All" : "Select All") {
                    if selected.count == items.count {
                        selected.removeAll()
                    } else {
                        selected = Set(items)
                    }
                }
                .font(.subheadline)
            }
        }
    }
}
