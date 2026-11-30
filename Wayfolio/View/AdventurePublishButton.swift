import SwiftUI

/// Publishes or unpublishes after a confirmation prompt.
struct AdventurePublishButton: View {
    @Bindable var adventure: Adventure
    @Binding var failureMessage: String?

    @State private var isConfirming = false

    private var isPublished: Bool { adventure.isPublished }

    private var title: String { isPublished ? "Set to Private" : "Publish" }

    private var systemImage: String { isPublished ? "arrow.down" : "arrow.up" }

    var body: some View {
        Button(title, systemImage: systemImage) {
            failureMessage = nil
            isConfirming = true
        }
        .sheet(isPresented: $isConfirming) {
            VStack(spacing: 16) {
                Text(title)
                    .font(.headline)

                Text(
                    isPublished
                        ? "This adventure will be hidden from Search."
                        : "This adventure will appear in Search for others."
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
        .task(id: failureMessage) {
            guard failureMessage != nil else { return }
            try? await Task.sleep(for: .seconds(4))
            failureMessage = nil
        }
    }

    private func commit() {
        defer { isConfirming = false }

        if isPublished {
            adventure.unpublish()
            failureMessage = nil
            return
        }
        let blockers = adventure.publishBlockers()
        guard blockers.isEmpty else {
            failureMessage = blockers.map(\.message).joined(separator: "\n")
            return
        }
        _ = adventure.publish()
    }
}
