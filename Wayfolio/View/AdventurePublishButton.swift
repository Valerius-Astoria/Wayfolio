import SwiftUI

/// Publishes or unpublishes after a confirmation prompt.
struct AdventurePublishButton: View {
    @Bindable var adventure: Adventure
    @Binding var isConfirming: Bool

    private var isPublished: Bool { adventure.isPublished }

    private var title: LocalizedStringKey { isPublished ? "Set to Private" : "Publish" }

    private var systemImage: String { isPublished ? "arrow.down" : "arrow.up" }

    var body: some View {
        Button(title, systemImage: systemImage) {
            isConfirming = true
        }
    }
}

/// Confirmation for publishing or hiding an adventure. Presented by `AdventureDetail`, not the toolbar button.
struct AdventurePublishConfirmation: View {
    @Bindable var adventure: Adventure
    /// Set when publishing is refused, so the detail page can show the alert after this sheet closes.
    @Binding var publishWasBlocked: Bool
    @Binding var isConfirming: Bool

    private var isPublished: Bool { adventure.isPublished }

    private var title: LocalizedStringKey { isPublished ? "Set to Private" : "Publish" }

    var body: some View {
        VStack(spacing: 16) {
            Text(title)
                .font(.headline)

            Text(
                isPublished
                    ? "“\(adventure.title)” will be removed from Search. People who already added a copy can keep it."
                    : "“\(adventure.title)” will appear in Search. Others can view it and add their own copy. They cannot edit your original."
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)

            Button(role: isPublished ? .destructive : nil) {
                commit()
            } label: {
                Text(title)
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
            }

            Button("Cancel", role: .cancel) {
                isConfirming = false
            }
            .font(.subheadline)
        }
        .padding()
        .presentationDetents([.height(240)])
    }

    private func commit() {
        defer { isConfirming = false }

        if isPublished {
            adventure.unpublish()
            return
        }
        publishWasBlocked = !adventure.publish()
    }
}
