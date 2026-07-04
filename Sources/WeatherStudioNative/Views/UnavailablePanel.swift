import SwiftUI

struct UnavailablePanel: View {
    var title: String
    var detail: String
    var symbolName: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: symbolName)
                .symbolRenderingMode(.hierarchical)
                .font(.system(size: 46, weight: .semibold))
                .foregroundStyle(.secondary)

            Text(title)
                .font(.title3.bold())

            Text(detail)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 360)
        }
        .padding(24)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
