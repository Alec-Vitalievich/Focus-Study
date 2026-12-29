import AppIntents
import SwiftUI

/// For Apple’s Shortcuts app. It gives back the time the timer ends, so a shortcut can silence the phone until then.
struct StartStudying: AppIntent {
    static let title: LocalizedStringResource = "Start Studying"
    static let description = IntentDescription("Starts a focus session in Benkyo Buddy and gives back the time it ends.")
    static let openAppWhenRun = true

    @Parameter(title: "Minutes", description: "Leave this empty to use the timer and rounds set in the app.", inclusiveRange: (1, 240))
    var minutes: Int?

    static var parameterSummary: some ParameterSummary { Summary("Start studying for \(\.$minutes) minutes") }

    @MainActor func perform() async throws -> some IntentResult & ReturnsValue<Date> {
        .result(value: try Studio.shared.startFromShortcut(minutes: minutes))
    }
}

struct BenkyoShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: StartStudying(), phrases: ["Start studying with \(.applicationName)", "Study with \(.applicationName)"],
                    shortTitle: "Start Studying", systemImageName: "book.fill")
    }
}

/// How to silence other apps. Only the phone’s own Focus can do that without a paid developer account.
struct QuietPage: View {
    @Environment(\.openURL) private var openURL
    var body: some View {
        Page(title: "A quiet phone", icon: "moon") {
            Hint("Your iPhone can silence every other app while you study. You set it up once in Apple’s Shortcuts app.")
            Text("Start and silence with one tap").font(.round(20, .heavy))
            steps(["In Shortcuts, tap + and add the action Start Studying from Benkyo Buddy.",
                   "Add the action Set Focus under it. Choose Do Not Disturb, and Turn On.",
                   "Tap the word after “until”, choose Time, and pick the Start Studying result as the time.",
                   "Tap the shortcut’s name at the top, then Add to Home Screen."])
            Hint("The timer and the quiet then start together, and the quiet ends with the timer. If you stop early, turn off Do Not Disturb in Control Centre.")
            Text("Or whenever the app is open").font(.round(20, .heavy))
            steps(["In Shortcuts, open Automation, tap + and choose App.",
                   "Choose Benkyo Buddy, Is Opened and Run Immediately, then add Set Focus and Turn On.",
                   "Make a second one with Is Closed and Turn Off."])
            Action(title: "Open Shortcuts", symbol: "arrow.up.forward.app.fill") {
                if let url = URL(string: "shortcuts://") { openURL(url) }
            }
            Hint("To let some people or apps through, open Focus in the Settings app.")
        }
    }
    private func steps(_ lines: [String]) -> some View {
        VStack(alignment: .leading, spacing: 13) {
            ForEach(lines.indices, id: \.self) { n in
                HStack(alignment: .firstTextBaseline, spacing: 11) {
                    Text("\(n + 1)").font(.round(15, .heavy)).foregroundStyle(Color.rose).frame(minWidth: 14)
                    Text(lines[n]).font(.round(16, .medium)).fixedSize(horizontal: false, vertical: true)
                }.accessibilityElement(children: .combine)
            }
        }.frame(maxWidth: .infinity, alignment: .leading).padding(17).tile()
    }
}
