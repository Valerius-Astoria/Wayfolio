import SwiftUI

struct AboutDetailView: View {
    enum Page: Hashable {
        case terms
        case contact

        var title: LocalizedStringKey {
            switch self {
            case .terms: "Terms of Use"
            case .contact: "Support & Feedback"
            }
        }
    }

    let page: Page
    private let issuesURL = URL(string: "https://github.com/Valerius-Astoria/Wayfolio/issues")!

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                switch page {
                case .terms: terms
                case .contact: support
                }
            }
            .frame(maxWidth: 600, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .navigationTitle(page.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var terms: some View {
        AboutDocumentBlock(
            title: "Using Wayfolio",
            text: "These terms apply to the Wayfolio iOS app. Wayfolio lets you plan adventures, organize routes, and add clues to places. Map details, routes, access, and opening hours may change. Check current conditions before you go, follow local rules, respect others’ privacy, and get permission before entering private property or taking photos where permission is required."
        )
        AboutDocumentBlock(
            title: "Publishing adventures",
            text: "Share only photos, screenshots, text, and other materials you own or have permission to share. Use original or licensed material and follow any attribution requirements. Publishing marks an adventure as public. Where sharing is available, a published adventure may appear in Search and other users may add a copy to their own adventures. Rights to third-party works and trademarks remain with their respective owners."
        )
        AboutDocumentBlock(
            title: "Prohibited content and conduct",
            text: "Do not post material that infringes copyright or privacy, exposes personal information or sensitive locations, harasses or threatens others, promotes hatred, contains sexually explicit material, or facilitates fraud. Do not use Wayfolio to harass, threaten, or harm anyone."
        )
        AboutDocumentBlock(
            title: "Review and reporting",
            text: "The Wayfolio team may reject, hide, or remove content that violates these terms and restrict misuse of publishing features. If you find a violation, see Support & Feedback for what to include in a report. Rights holders may provide information about their rights or authorization."
        )
        
        HStack {
            Spacer()
            NavigationLink(value: Page.contact) {
                AboutDocumentAction(title: "Support & Feedback", icon: "arrow.right")
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var support: some View {
        AboutDocumentBlock(
            title: "App issues and feedback",
            text: "Use the public Wayfolio GitHub issue tracker for bug reports and feature ideas. For a bug, include the app version, iOS version, device model, what you expected, what happened, and steps to reproduce it. Leave out passwords, verification codes, login tokens, and any itinerary or photo that contains sensitive information."
        )
       
        
        AboutDocumentBlock(
            title: "Content reports and copyright notices",
            text: "Identify the adventure, place, or work involved, include a link if available, and describe the problem and the action you are requesting. For a copyright notice, identify the original work, who owns the rights, and whether you are the rights holder or their authorized representative."
        )
        AboutDocumentBlock(
            title: "Privacy and deletion requests",
            text: "Email one of the contacts above with a description of the information you want corrected or removed and enough context to locate it. Keep personal details and sensitive material out of public GitHub issues."
        )
        
        VStack(alignment: .leading, spacing: 12) {
            AboutDocumentBlock(
                title: "Email the Wayfolio team",
                text: nil
            )
            emailContact("Yiming Wang", address: "valeriusastoria@qq.com")
            emailContact("Ying Lv", address: "1152659791@qq.com")
        }
        
        HStack {
            Spacer()
            Link(destination: issuesURL) {
                AboutDocumentAction(title: "Open GitHub Issues", icon: "arrow.up.right")
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func emailContact(_ name: String, address: String) -> some View {
        if let destination = URL(string: "mailto:\(address)") {
            Link(destination: destination) {
                HStack {
                    Text(verbatim: name)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(verbatim: address)
                        .foregroundStyle(Color.accentColor)
                }
                .frame(minHeight: 22, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }
}

private struct AboutDocumentBlock: View {
    let title: LocalizedStringKey
    let text: LocalizedStringKey?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
            if let text {
                Text(text)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .lineSpacing(4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct AboutDocumentAction: View {
    let title: LocalizedStringKey
    let icon: String

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.body.weight(.semibold))
            Image(systemName: icon)
                .font(.footnote.weight(.semibold))
                .accessibilityHidden(true)
        }
        .foregroundStyle(Color.accentColor)
        .frame(minHeight: 44)
        .contentShape(.rect)
    }
}
