import ActivityKit
import SwiftUI
import WidgetKit

@main struct PetalTimerBundle: WidgetBundle {
    var body: some Widget { PetalTimer() }
}

struct PetalTimer: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StudyActivity.self) { context in
            let (state, done) = context.state.showing(context.isStale)
            LockScreen(state: state, done: done)
                .activityBackgroundTint(color(state.tint)).activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let (state, done) = context.state.showing(context.isStale)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Badge(state: state, size: 40).padding(.leading, 4) }
                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 1) {
                        Text(state.heading(done)).font(.system(.headline, design: .rounded)).lineLimit(1)
                        if state.focus { Text(state.subject).font(.system(.caption, design: .rounded)).foregroundStyle(.secondary).lineLimit(1) }
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Clock(state: state, done: done).font(.system(.title2, design: .rounded).bold()).frame(width: 82, alignment: .trailing)
                }
                DynamicIslandExpandedRegion(.bottom) { Bar(state: state, done: done).tint(light(state.tint)).padding(.horizontal, 6) }
            } compactLeading: {
                Image(systemName: state.symbol).foregroundStyle(light(state.tint))
            } compactTrailing: {
                Clock(state: state, done: done).font(.system(.body, design: .rounded).weight(.semibold)).frame(maxWidth: 58)
            } minimal: {
                Image(systemName: done ? "checkmark" : state.symbol).foregroundStyle(light(state.tint))
            }.keylineTint(light(state.tint))
        }
    }
}

private func color(_ hex: Int) -> Color {
    Color(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
}
/// The Dynamic Island is black, so the colour is mixed with white there.
private func light(_ hex: Int) -> Color {
    func mix(_ part: Int) -> Double { 0.5 + Double(part & 255) / 510 }
    return Color(red: mix(hex >> 16), green: mix(hex >> 8), blue: mix(hex))
}

private extension StudyActivity.ContentState {
    var symbol: String { focus ? "book.fill" : "cup.and.saucer.fill" }
    func heading(_ done: Bool) -> String {
        if done { return focus ? "Great work!" : "Break finished" }
        if paused != nil { return "Paused" }
        return focus ? "Focus" : "Break"
    }
    func note(_ done: Bool) -> String {
        if done { return focus ? "Open Benkyo Buddy for your coins" : "Ready for another session?" }
        return focus ? subject : "Rest a little"
    }
}

private struct LockScreen: View {
    let state: StudyActivity.ContentState
    let done: Bool
    var body: some View {
        VStack(spacing: 11) {
            HStack(spacing: 12) {
                Badge(state: state, size: 44)
                VStack(alignment: .leading, spacing: 1) {
                    Text(state.heading(done)).font(.system(.headline, design: .rounded))
                    Text(state.note(done)).font(.system(.subheadline, design: .rounded)).lineLimit(1)
                }
                Spacer(minLength: 8)
                if !done {
                    Clock(state: state, done: done).font(.system(size: 34, weight: .bold, design: .rounded)).frame(width: 128, alignment: .trailing)
                }
            }
            Bar(state: state, done: done).tint(.white)
        }.foregroundStyle(.white).padding(16)
    }
}

private struct Badge: View {
    let state: StudyActivity.ContentState
    let size: CGFloat
    var body: some View {
        Image(systemName: state.symbol).font(.system(size: size * 0.42, weight: .bold)).foregroundStyle(.white)
            .frame(width: size, height: size).background(.white.opacity(0.22), in: Circle()).accessibilityHidden(true)
    }
}

/// iOS keeps this counting while the app is asleep.
private struct Clock: View {
    let state: StudyActivity.ContentState
    let done: Bool
    var body: some View {
        Group {
            if done { Image(systemName: "checkmark") }
            else if let left = state.paused {
                Text(left >= 3600 ? String(format: "%d:%02d:%02d", left / 3600, left % 3600 / 60, left % 60) : String(format: "%d:%02d", left / 60, left % 60))
            }
            else { Text(timerInterval: state.start...max(state.start, state.end), countsDown: true) }
        }.monospacedDigit().multilineTextAlignment(.trailing).lineLimit(1).minimumScaleFactor(0.6)
    }
}

private struct Bar: View {
    let state: StudyActivity.ContentState
    let done: Bool
    var body: some View {
        Group {
            if done { ProgressView(value: 1) }
            else if let left = state.paused { ProgressView(value: min(1, max(0, 1 - Double(left) / state.length))) }
            else {
                ProgressView(timerInterval: state.start...max(state.start, state.end), countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
            }
        }.progressViewStyle(.linear).accessibilityHidden(true)
    }
}
