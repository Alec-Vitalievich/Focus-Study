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
        var length: TimeInterval { max(1, end.timeIntervalSince(start)) }
    }
    var session: UUID
}
