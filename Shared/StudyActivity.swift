import ActivityKit
import Foundation

/// What the Lock Screen timer shows. The app and the PetalTimer extension both use this file.
struct StudyActivity: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var focus: Bool
        var subject: String
        /// The time the whole session would have started without its pauses.
        var start: Date
        var end: Date
        /// Seconds left while paused.
        var paused: Int?
        /// The app’s own colour, dark enough for white text.
        var tint: Int
        /// When the break or focus session that follows by itself ends.
        var nextEnd: Date?
        var nextTint: Int?
        /// Once this part has run out, what follows it. `done` means that nothing does.
        func showing(_ ended: Bool) -> (state: ContentState, done: Bool) {
            guard ended, let nextEnd else { return (self, ended) }
            return (ContentState(focus: !focus, subject: subject, start: end, end: nextEnd, paused: nil, tint: nextTint ?? tint), false)
        }
        var length: TimeInterval { max(1, end.timeIntervalSince(start)) }
    }
    var session: UUID
}
