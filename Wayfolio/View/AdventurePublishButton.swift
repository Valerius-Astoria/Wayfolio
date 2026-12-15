import SwiftUI

/// Publishes or unpublishes after a confirmation prompt.
struct AdventurePublishButton: View {
    @Bindable var adventure: Adventure
    @Binding var isConfirming: Bool

    private var isPublished: Bool { adventure.isPublished }

    private var title: LocalizedStringKey {
        if adventure.isPublicationPending { return "Publishing" }
        return isPublished ? "Published" : "Publish"
    }

    private var systemImage: String {
        if adventure.isPublicationPending { return "clock.arrow.circlepath" }
        return isPublished ? "checkmark.circle" : "arrow.up"
    }

    var body: some View {
        Button(title, systemImage: systemImage) {
            isConfirming = true
        }
    }
}

/// Confirmation for publishing or hiding an adventure. Presented by `AdventureDetail`, not the toolbar button.
///
/// Saving never changes the public version. Only Publish or Publish Update does.
struct AdventurePublishConfirmation: View {
    @Bindable var adventure: Adventure
    @Environment(SyncEngine.self) private var sync: SyncEngine?
    /// Set when publishing is refused, so the detail page can show the alert after this sheet closes.
    @Binding var publishWasBlocked: Bool
    @Binding var isConfirming: Bool
    @State private var isAuthenticating = false

    private var isPublished: Bool { adventure.isPublished }
    private var isGuest: Bool { adventure.owner.uid == nil }

    private var title: LocalizedStringKey {
        if isGuest { return "Sign Up or Log In to Publish" }
        return isPublished ? "Published" : "Publish"
    }

    private var explanation: LocalizedStringKey {
        if isGuest {
            return "Publishing needs an account. Your adventure stays on this device until you publish it."
        }
        if isPublished {
            return "People see the version you last published. Publish Update shares your latest edits. Set to Private removes “\(adventure.title)” from Search. People who already added a copy keep it."
        }
        return "“\(adventure.title)” will appear in Search. Others can view it and add their own copy. They cannot edit your original."
    }

    var body: some View {
        VStack(spacing: 16) {
            Text(title)
                .font(.headline)

            Text(explanation)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if adventure.isPublicationPending {
                Label(
                    sync?.isOnline == false ? "Will publish when you're back online" : "Publishing…",
                    systemImage: "clock.arrow.circlepath"
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
            }

            if isGuest {
                actionButton("Sign Up / Log In", dismissesPrompt: false) {
                    isAuthenticating = true
                }
            } else {
                actionButton(isPublished ? "Publish Update" : "Publish") {
                    publishWasBlocked = !adventure.publish()
                }
                if isPublished {
                    actionButton("Set to Private", role: .destructive) {
                        adventure.unpublish()
                    }
                }
            }

            Button("Cancel", role: .cancel) {
                isConfirming = false
            }
            .font(.subheadline)
        }
        .padding()
        .presentationDetents([.height(isPublished ? 340 : 260)])
        // Once signed in, this prompt offers Publish in place of Sign Up / Log In.
        .sheet(isPresented: $isAuthenticating) {
            AuthView()
        }
    }

    private func actionButton(_ label: LocalizedStringKey, role: ButtonRole? = nil, dismissesPrompt: Bool = true,
                              action: @escaping () -> Void) -> some View {
        Button(role: role) {
            action()
            if dismissesPrompt { isConfirming = false }
        } label: {
            Text(label)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
        }
    }
}
