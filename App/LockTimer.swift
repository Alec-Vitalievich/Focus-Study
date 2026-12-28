import ActivityKit
import Foundation

/// Shows the running timer on the Lock Screen and in the Dynamic Island. iOS needs the PetalTimer extension for that.
/// Without it, for example inside LiveContainer, nothing here runs and the rest of the app works as usual.
@MainActor final class LockTimer {
    static let shared = LockTimer()
    static let setting = "lockTimer"
    private static let lastSession = "lockTimerSession"
    typealias State = StudyActivity.ContentState

    /// True when iOS installed this app itself, together with its extension.
    static let supported: Bool = {
        guard Bundle.main.bundlePath.localizedCaseInsensitiveContains("/Containers/Bundle/Application/"),
              let folder = Bundle.main.builtInPlugInsURL else { return false }
        return FileManager.default.fileExists(atPath: folder.appending(path: "PetalTimer.appex").path)
    }()
    static var allowed: Bool { ActivityAuthorizationInfo().areActivitiesEnabled }
    private static var on: Bool { UserDefaults.standard.object(forKey: setting) as? Bool ?? true }

    private struct Wanted: Equatable {
        var session: UUID
        var state: State
    }
    private var wanted: Wanted?
    private var changes = 0
    private var working = false

    func show(_ run: Run?, subject: String) {
        guard Self.supported else { return }
        wanted = Self.on ? run.map { Wanted(session: $0.id, state: Self.state($0, subject)) } : nil
        changes += 1
        guard !working else { return }
        working = true
        // One change at a time, and the newest one wins.
        Task {
            var seen = -1
            while seen != changes {
                seen = changes
                await apply(wanted)
            }
            working = false
        }
    }
    private static func state(_ run: Run, _ subject: String) -> State {
        let now = Date.now, left = run.remaining(now)
        let end = run.deadline ?? now.addingTimeInterval(left)
        let focus = run.mode == .focus
        // iOS lets the Lock Screen change by itself once, so it gets the next part of the rounds in advance.
        let next = run.phases.dropFirst().first
        func tint(_ focus: Bool) -> Int { Int(LookStore.shared.look.tint(focus ? 0xCF5569 : 0x418573)) }
        return State(focus: focus, subject: String(subject.prefix(42)), start: end.addingTimeInterval(-run.duration), end: end,
                     paused: run.started == nil ? Int(left.rounded(.up)) : nil,
                     tint: tint(focus), nextEnd: next?.end, nextTint: next.map { tint($0.mode == .focus) })
    }
    private func apply(_ wanted: Wanted?) async {
        var current: Activity<StudyActivity>?
        for activity in Activity<StudyActivity>.activities {
            let live = activity.activityState == .active || activity.activityState == .stale
            if live, current == nil, activity.attributes.session == wanted?.session { current = activity }
            else { await activity.end(nil, dismissalPolicy: .immediate) }
        }
        guard let wanted else { return }
        let content = ActivityContent(state: wanted.state, staleDate: wanted.state.paused == nil ? wanted.state.end : nil)
        if let current {
            await current.update(content)
        } else if Self.allowed, wanted.state.end > .now, UserDefaults.standard.string(forKey: Self.lastSession) != wanted.session.uuidString {
            // Once per session, so a timer swiped off the Lock Screen stays off.
            if (try? Activity<StudyActivity>.request(attributes: StudyActivity(session: wanted.session), content: content, pushType: nil)) != nil {
                UserDefaults.standard.set(wanted.session.uuidString, forKey: Self.lastSession)
            }
        }
    }
}
