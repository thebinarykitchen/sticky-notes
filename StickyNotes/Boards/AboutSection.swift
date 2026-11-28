import AccessibilityIdentifiers
import AppUI
import SwiftUI

/// The bottom of the list of boards, shared from AppUI: version, support and privacy policy. App
/// Review looks for all three, and `PreflightTests` checks they are there.
struct AboutSection: View {
    var body: some View {
        AboutSettingsSection(
            identifiers: AboutSettingsIdentifiers(
                versionRow: A11y.About.versionRow,
                supportLink: A11y.About.supportLink,
                privacyLink: A11y.About.privacyLink
            )
        )
    }
}

#Preview {
    List {
        AboutSection()
    }
}
