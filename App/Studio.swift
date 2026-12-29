import SwiftUI
import UserNotifications
import AVFoundation

enum Panel: String, Identifiable {
    case avatar, settings, decor, town, shop, treats, friends, journal, tasks, duration, blocking, reward, exams, quiet
    var id: String { rawValue }
    var height: PresentationDetent {
        switch self {
        case .duration: return .height(465)
        default: return .large
        }
    }
}

@MainActor final class Studio: ObservableObject {
    /// One for the whole app, so a shortcut can reach it too.
    static let shared = Studio()
    static let awakeSetting = "keepAwake"
    @Published var data: Profile {
        didSet {
            persist()
            if data.history.count != oldValue.history.count || data.goals != oldValue.goals { refreshGoal() }
            if data.music != oldValue.music || data.tune != oldValue.tune { updateMusic() }
            if data.current?.id != oldValue.current?.id || data.current?.deadline != oldValue.current?.deadline { showTimer() }
            if data.sharing && (data.current?.deadline != oldValue.current?.deadline || data.place != oldValue.place ||
                data.name != oldValue.name || data.look != oldValue.look || data.history.count != oldValue.history.count) {
                sync()
            }
        }
    }
    /// Today’s goal progress. Kept here so the home screen doesn’t add up the history each time it’s drawn.
    @Published private(set) var goalDay: GoalDay?
    @Published var panel: Panel?
    @Published var receipt: Receipt?
    @Published var message: String?
    @Published var offeringAlerts = false
    let friends = CircleService()
    private var rewardWaiting = false
    private var bell: AVAudioPlayer?
    private var storage = URL.applicationSupportDirectory.appending(path: "Study.json")
    private var canSave = true
    private var unreadable = false

    init() {
        do {
            try FileManager.default.createDirectory(at: URL.applicationSupportDirectory, withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: storage.path) {
                data = try JSONDecoder().decode(Profile.self, from: Data(contentsOf: storage))
            } else { data = Profile() }
        } catch {
            data = Profile()
            canSave = false
            unreadable = true
            message = "Your save could not be read. It has been kept intact, and new changes won’t be saved. If you have a backup, restore it in Settings."
        }
        #if DEBUG
        if let value = ProcessInfo.processInfo.environment["PETAL_PREVIEW"], !value.isEmpty {
            canSave = false
            unreadable = false
            data = Profile()
            if let destination = Place(rawValue: value) { data.place = destination }
            if value == "Tea" || value == "avatar" { data.owned.insert(.kimono); data.look.outfit = .kimono }
            if value == "journal" {
                for i in 0...5 {
                    let end = Calendar.current.date(byAdding: .day, value: -i, to: Date())!
                    let span = WorkSpan(start: end.addingTimeInterval(-3600), duration: Double([1350,2700,1800,3000,2100,3300][i]))
                    data.history.append(Entry(id: UUID(), subject: data.subjects[i % 3].id, spans: [span], coins: 0))
                }
                data.setGoal(30, at: Calendar.current.date(byAdding: .day, value: -5, to: Date())!)
            }
            panel = Panel(rawValue: value)
            if value == "running" { data.begin(at: Date() - 125) }
            if value == "finishLater" { data.begin(at: Date() - 40, seconds: 60) }
            if value == "finish" { data.begin(at: Date() - 57, seconds: 60) }
            if value == "furnished" {
                data.owned.formUnion([.tatamiBed, .kotatsu, .makeupTable, .bookcase, .lamp, .sakura, .rug, .wallShelf, .kitten, .paperLamp, .matcha, .onigiri])
                data.putAway(.lowTable)
                for (item, x, y) in [(Item.rug, 0.5, 0.96), (.tatamiBed, 0.22, 0.86), (.kotatsu, 0.56, 0.95), (.makeupTable, 0.83, 0.75), (.bookcase, 0.36, 0.70), (.wallShelf, 0.8, 0.36), (.paperLamp, 0.62, 0.69)] {
                    data.place(item, at: Spot(x: x, y: y))
                }
                for item in [Item.lamp, .sakura, .kitten] { data.bringHome(item) }
                data.paint = ["kotatsu": 2, "rug": 5]
                data.look.skin = 0xB5774B
                (data.look.hair, data.look.fringe, data.look.color) = (.curls, .curly, 0x2E2629)
                data.look.outfit = .mint
                data.look.glasses = true
                data.treat = .matcha
            }
            if value == "cosy" {
                data.owned = Set(Item.allCases)
                data.putAway(.lowTable)
                for (item, x, y) in [(Item.rugHeart, 0.48, 0.97), (.canopyBed, 0.17, 0.82), (.desk, 0.5, 0.96), (.fireplace, 0.76, 0.69), (.catTower, 0.93, 0.80), (.wallArt, 0.33, 0.36),
                                     (.lanterns, 0.76, 0.24), (.beanbag, 0.78, 0.95)] {
                    data.place(item, at: Spot(x: x, y: y))
                }
                for item in [Item.teaSet, .musicBox] { data.bringHome(item) }
                (data.floor, data.wall, data.roomSeat) = (.herringbone, 2, .desk)
                (data.look.hair, data.look.fringe) = (.long, .swept)
            }
            if value == "rounds" || value == "roundBreak" {
                data.subjects[0].note = "Chapter 4, question 7"
                data.rounds = 4
                data.exams = [Exam(name: "Biology exam", day: Exam.midday(Date() + 86400 * 12), subject: data.selected)]
                data.setGoal(60, at: Date())
                // The first focus session is about to end, or has just ended.
                if value == "roundBreak" { data.begin(at: Date() - 1490) }
            }
            if value == "quickRounds" {
                data.current = Run(mode: .focus, subject: data.selected, duration: 60, protected: false, rounds: Rounds(count: 2, focus: 60, rest: 40), started: Date())
            }
            if value == "shortcut" {
                Task { @MainActor in
                    let intent = StartStudying()
                    intent.minutes = 40
                    _ = try? await intent.perform()
                }
            }
            if value == "rich" {
                data.balance = 5000
                data.treat = nil
            }
            if value == "resting" {
                data.owned.insert(.onigiri)
                (data.treat, data.mode, data.place) = (.onigiri, .rest, .cafe)
                data.begin(at: Date() - 5)
            }
        }
        #endif
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
        bell = player("Bell")
        updateMusic()
        refreshGoal()
        AutoBackup.shared.use(.init(title: "Benkyo Buddy backup") { [weak self] in
            guard let self, self.canSave else { throw CocoaError(.fileReadCorruptFile) }
            let backup = Backup(profile: self.data)
            return {
                let encoder = JSONEncoder()
                encoder.outputFormatting = .sortedKeys
                return try encoder.encode(backup)
            }
        })
    }
    /// There is something to lose, and it could be read.
    var worthBackingUp: Bool { canSave && !data.history.isEmpty }
    /// Keeps the Lock Screen in step with the timer.
    func showTimer() {
        let run = data.current
        LockTimer.shared.show(run, subject: data.subjects.first { $0.id == run?.subject }?.name ?? "")
        // iOS forgets this when the app closes.
        UIApplication.shared.isIdleTimerDisabled = run?.started != nil && UserDefaults.standard.bool(forKey: Studio.awakeSetting)
    }
    private func refreshGoal() {
        let latest = data.goalDay(at: Date())
        if latest != goalDay { goalDay = latest }
    }
    private func player(_ name: String) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "Artwork") else { return nil }
        return try? AVAudioPlayer(contentsOf: url)
    }
    func updateMusic() {
        MusicBox.shared.set(on: data.music, only: data.tune)
    }
    func persist() {
        guard canSave else { return }
        do { try JSONEncoder().encode(data).write(to: storage, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]) }
        catch { message = "Unable to save your changes. Check your device storage." }
    }
    func restore(_ profile: Profile) throws {
        guard data.current == nil else { return }
        if unreadable {
            // Keep the save that couldn’t be read, and start a new one from the backup.
            if FileManager.default.fileExists(atPath: storage.path) {
                let kept = "Study unreadable \(Int(Date().timeIntervalSince1970)).json"
                try FileManager.default.moveItem(at: storage, to: URL.applicationSupportDirectory.appending(path: kept))
            }
            unreadable = false
            canSave = true
        }
        guard canSave else { throw CocoaError(.fileWriteNoPermission) }
        let alerts = profile.alerts
        data = profile
        rewardWaiting = false
        refreshGoal()
        // Notification permission belongs to each device.
        Task { _ = await setAlerts(alerts) }
    }
    func sync() {
        guard data.sharing else { return }
        let snapshot = FriendCard(data)
        Task { await friends.refresh(snapshot) }
    }
    func foreground() {
        if data.blocking && !Blocker.authorized {
            data.blocking = false
            data.current?.protected = false
            Blocker.clear()
            message = "Screen Time access is off. You can still earn the regular study rate."
        }
        check()
        refreshGoal()
        if data.current?.deadline == nil { Blocker.clear() }
        updateMusic()
        showTimer()
        sync()
        // After moving to a new phone, iOS may need to be asked again.
        if data.alerts {
            Task {
                if await alertStatus() == .notDetermined && data.alerts {
                    data.alerts = false
                    data.alertsOffered = false
                }
            }
        }
    }
    private func alertStatus() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }
    /// True when timer notifications are on here but have been turned off in the Settings app.
    func alertsBlocked() async -> Bool {
        guard data.alerts else { return false }
        return await alertStatus() == .denied
    }

    func start(together: FriendCard? = nil) {
        guard data.current == nil else { return }
        let onHome = panel == nil
        let now = Date()
        var next = data
        if let friend = together {
            guard let end = friend.until, end.timeIntervalSince(now) > 1, end.timeIntervalSince(now) <= 14400 else {
                message = "This study session has ended."
                return
            }
            next.place = friend.place
            next.mode = .focus
            next.begin(at: now, seconds: end.timeIntervalSince(now), companion: friend.name)
        } else { next.begin(at: now) }
        activate(next)
        // Ask once, with the timer already running. A closing sheet would swallow the question.
        if data.current != nil && onHome && canSave && !data.alerts && !data.alertsOffered {
            data.alertsOffered = true
            offeringAlerts = true
        }
    }
    /// Starts focusing and returns when it ends, after all its rounds. A session that’s already running carries on.
    func startFromShortcut(minutes: Int?) throws -> Date {
        check()
        if data.current == nil {
            var next = data
            next.mode = .focus
            next.begin(at: Date(), seconds: minutes.map { Double($0 * 60) })
            activate(next)
        } else if data.current?.started == nil { togglePause() }
        guard let end = data.current?.phases.last?.end else { throw CocoaError(.featureUnsupported) }
        return end
    }
    func skipBreak() {
        var next = data
        next.skipBreak(at: Date())
        move(to: next)
    }
    /// Shows a timer that has moved on by itself.
    private func move(to next: Profile) {
        var next = next
        Blocker.clear()
        if let run = next.current, run.protected, let end = run.deadline {
            do { try Blocker.enable(until: end) } catch { next.current?.protected = false }
        }
        data = next
        scheduleAlert()
    }
    private func activate(_ next: Profile) {
        guard let session = next.current, let end = session.deadline else { return }
        if session.protected {
            do { try Blocker.enable(until: end) }
            catch {
                panel = nil
                message = "App block couldn’t start. " + error.localizedDescription
                return
            }
        }
        data = next
        panel = nil
        scheduleAlert()
    }
    func togglePause() {
        guard let run = data.current else { return }
        let date = Date()
        if run.remaining(date) <= 0 { check(); return }
        if run.started == nil {
            var next = data
            next.current?.started = date
            activate(next)
        } else {
            Blocker.clear()
            data.current?.pause(date)
            scheduleAlert()
        }
    }
    func check() {
        if let run = data.current, run.remaining(.now) <= 0 {
            var next = data
            let ended = next.advance(to: .now)
            move(to: next)
            bell?.play()
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            if let ended { show(ended) }
        }
        if let goalDay, goalDay.end <= .now { refreshGoal() }
    }
    /// Stops early.
    func finish() {
        // It may have run out while the question was open.
        check()
        guard data.current != nil else { return }
        Blocker.clear()
        let ended = data.finish(at: Date())
        scheduleAlert()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        if let ended { show(ended) }
    }
    private func show(_ ended: Receipt) {
        receipt = ended
        // Changing the panel would throw away an unsaved character, room or date (the journal opens those too), or close a backup in progress.
        if let panel, [.avatar, .decor, .settings, .exams, .journal].contains(panel) { rewardWaiting = true }
        else {
            rewardWaiting = false
            panel = .reward
        }
    }
    /// Shows a reward that was held back while something was being edited.
    func sheetClosed() {
        guard rewardWaiting, panel == nil else { return }
        rewardWaiting = false
        if data.current == nil { panel = .reward }
    }
    /// Returns false when notifications were requested but iOS doesn’t allow them.
    func setAlerts(_ enabled: Bool) async -> Bool {
        var granted = false
        if enabled { granted = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) == true }
        data.alerts = granted
        scheduleAlert()
        return granted || !enabled
    }
    func scheduleAlert() {
        let center = UNUserNotificationCenter.current()
        // The first one kept its name from before there were rounds.
        let ids = (0..<Rounds.most * 2).map { $0 == 0 ? "PetalStudy.session" : "PetalStudy.session.\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        center.removeDeliveredNotifications(withIdentifiers: ids)
        guard data.alerts, let run = data.current else { return }
        let phases = run.phases
        var number = run.rounds?.number ?? 1
        for (n, phase) in phases.enumerated() where n < ids.count {
            let content = UNMutableNotificationContent()
            if n == phases.count - 1 {
                content.title = phase.mode == .focus ? "Focus session complete" : "Break finished"
                content.body = phase.mode == .focus ? "Your coins are ready. Time to stretch!" : "Ready for another study session?"
            } else if phase.mode == .focus {
                content.title = "Break time!"
                content.body = "Round \(number) of \(run.rounds?.count ?? 1) is done. Rest for \(timeText(run.rounds?.rest ?? 0))."
            } else {
                number += 1
                content.title = "Back to it, study buddy"
                content.body = "Round \(number) of \(run.rounds?.count ?? 1) has started."
            }
            content.sound = .default
            guard phase.end > Date() else { continue }
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, phase.end.timeIntervalSinceNow), repeats: false)
            center.add(UNNotificationRequest(identifier: ids[n], content: content, trigger: trigger)) { _ in }
        }
    }
}
