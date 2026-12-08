import SwiftUI

struct StepBadge: View {
    let count: Int
    let isSelected: Bool

    var body: some View {
        Text("\(count) steps")
            .font(.system(size: 10, weight: .semibold, design: .rounded))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                Capsule()
                    .fill(isSelected ? Color.white.opacity(0.25) : Color.accentColor.opacity(0.15))
            )
            .foregroundStyle(isSelected ? .white : Color.accentColor)
    }
}
