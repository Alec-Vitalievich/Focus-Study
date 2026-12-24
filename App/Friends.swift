import SwiftUI
import CloudKit

/// Only this small snapshot is shared. Neither subjects nor app selection tokens leave the device.
struct FriendCard: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var look: Look
    var week: Double
    var month: Double
    var weekEnds: Date
    var monthEnds: Date
    var place: Place
    var until: Date?
    var active: Bool { (until ?? .distantPast) > Date() }
    init(_ p: Profile) {
        id = ""
        name = p.name
        look = p.look
        let w = Report(p.history, around: .now, month: false)
        let m = Report(p.history, around: .now, month: true)
        week = w.total
        month = m.total
        weekEnds = w.period.end
        monthEnds = m.period.end
        place = p.current?.mode == .focus && p.current?.deadline != nil ? p.place : .bedroom
        until = p.current?.mode == .focus ? p.current?.deadline : nil
    }
    var summary: String {
        let w = Date() < weekEnds ? timeText(week) : "–"
        let m = Date() < monthEnds ? timeText(month) : "–"
        return "\(w) this week  ·  \(m) this month"
    }
}

@MainActor final class InvitationCenter: ObservableObject {
    static let shared = InvitationCenter()
    @Published var invitation: CKShare.Metadata?
}

final class PetalDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = PetalSceneDelegate.self
        return configuration
    }
}
final class PetalSceneDelegate: NSObject, UIWindowSceneDelegate {
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        if let info = connectionOptions.cloudKitShareMetadata { InvitationCenter.shared.invitation = info }
    }
    func windowScene(_ windowScene: UIWindowScene, userDidAcceptCloudKitShareWith cloudKitShareMetadata: CKShare.Metadata) {
        InvitationCenter.shared.invitation = cloudKitShareMetadata
    }
}

struct StudyCircle: Identifiable {
    let share: CKShare
    let members: [FriendCard]
    var id: String { share.recordID.zoneID.zoneName }
}

/// A separate private CloudKit zone for each invitation. The zone share is invite-only.
/// Compare-and-save retries prevent simultaneous changes from dropping a friend's update.
@MainActor final class CircleService: ObservableObject {
    @Published var circles: [StudyCircle] = []
    @Published var edit: StudyCircle?
    @Published var busy = false
    @Published var problem: String?
    private var queued: FriendCard?
    private let prefix = "PetalCircle-"
    private var container: CKContainer { CKContainer.default() }

    private func ready() async throws -> String {
        #if targetEnvironment(simulator) || COMMUNITY_IPA
        guard let team = Bundle.main.object(forInfoDictionaryKey: "PetalTeam") as? String,
              !team.isEmpty else { throw ServiceError.simulator }
        #endif
        guard try await container.accountStatus() == .available else { throw ServiceError.account }
        return try await container.userRecordID().recordName
    }
    enum ServiceError: LocalizedError {
        case simulator, account, unreadable
        var errorDescription: String? {
            switch self {
            case .simulator: return "Live sharing needs an Apple developer team and an iCloud container in Xcode. Sign in to iCloud once they’re configured."
            case .account: return "Sign in to iCloud and enable iCloud Drive to invite friends."
            case .unreadable: return "This invite could not be opened. Ask your friend to send a new one."
            }
        }
    }
    func invite(_ user: FriendCard) async -> Bool {
        guard !busy else { return false }
        busy = true
        defer { idle() }
        do {
            var me = user
            me.id = try await ready()
            let db = container.privateCloudDatabase
            let zone = try await db.save(CKRecordZone(zoneName: prefix + UUID().uuidString))
            let share = CKShare(recordZoneID: zone.zoneID)
            share[CKShare.SystemFieldKey.title] = "Study with \(me.name) in Petal Study" as CKRecordValue
            share.publicPermission = .none
            let root = CKRecord(recordType: "StudyCircle", recordID: .init(recordName: "progress", zoneID: zone.zoneID))
            root["cards"] = try JSONEncoder().encode([me]) as CKRecordValue
            let result = try await db.modifyRecords(saving: [share, root], deleting: [], atomically: true)
            guard let saved = try result.saveResults[share.recordID]?.get() as? CKShare else { throw ServiceError.unreadable }
            _ = try result.saveResults[root.recordID]?.get()
            let circle = StudyCircle(share: saved, members: [])
            circles.append(circle)
            edit = circle
            problem = nil
            return true
        } catch { problem = error.localizedDescription; return false }
    }
    func accept(_ metadata: CKShare.Metadata) async -> Bool {
        guard !busy else { return false }
        busy = true
        defer { idle() }
        do {
            _ = try await ready()
            guard metadata.containerIdentifier == container.containerIdentifier,
                  metadata.share.recordID.zoneID.zoneName.hasPrefix(prefix) else { throw ServiceError.unreadable }
            _ = try await container.accept(metadata)
            problem = nil
            return true
        } catch { problem = error.localizedDescription; return false }
    }
    private func idle() {
        busy = false
        if let pending = queued {
            queued = nil
            Task { await refresh(pending) }
        }
    }
    func refresh(_ user: FriendCard) async {
        if busy { queued = user; return }
        busy = true
        defer { idle() }
        do {
            var me = user
            me.id = try await ready()
            var rooms = [StudyCircle]()
            var failure: String?
            for db in [container.privateCloudDatabase, container.sharedCloudDatabase] {
                let zones = try await db.allRecordZones()
                for zone in zones where zone.zoneID.zoneName.hasPrefix(prefix) {
                    do {
                        let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zone.zoneID)
                        guard let share = try await db.record(for: shareID) as? CKShare else { continue }
                        let others = try await merge(me, db: db, zoneID: zone.zoneID)
                        rooms.append(StudyCircle(share: share, members: others))
                    } catch let error as CKError where [.unknownItem, .zoneNotFound, .userDeletedZone].contains(error.code) {
                        continue
                    } catch { failure = error.localizedDescription }
                }
            }
            circles = rooms.sorted { $0.id < $1.id }
            problem = failure
        } catch { problem = error.localizedDescription }
    }
    private func merge(_ me: FriendCard, db: CKDatabase, zoneID: CKRecordZone.ID, retries: Int = 2) async throws -> [FriendCard] {
        let record = try await db.record(for: .init(recordName: "progress", zoneID: zoneID))
        guard let data = record["cards"] as? Data else { throw ServiceError.unreadable }
        var all = try JSONDecoder().decode([FriendCard].self, from: data)
        let others = all.filter { $0.id != me.id }
        if all.first(where: { $0.id == me.id }) != me {
            all = others + [me]
            record["cards"] = try JSONEncoder().encode(all) as CKRecordValue
            do {
                let result = try await db.modifyRecords(saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged)
                _ = try result.saveResults[record.recordID]?.get()
            } catch let e as CKError where retries > 0 && e.code == .serverRecordChanged {
                return try await merge(me, db: db, zoneID: zoneID, retries: retries - 1)
            }
        }
        return others
    }
    func remove(_ circle: StudyCircle, user: FriendCard) async {
        // A refresh runs every few seconds, so wait for it. Otherwise leaving would silently do nothing.
        while busy { try? await Task.sleep(for: .milliseconds(200)) }
        guard circles.contains(where: { $0.id == circle.id }) else { return }
        busy = true
        defer { idle() }
        do {
            let id = try await ready()
            let share = circle.share
            if share.currentUserParticipant?.role == .owner {
                _ = try await container.privateCloudDatabase.deleteRecordZone(withID: share.recordID.zoneID)
            } else {
                let db = container.sharedCloudDatabase
                let root = try await db.record(for: .init(recordName: "progress", zoneID: share.recordID.zoneID))
                if let bytes = root["cards"] as? Data {
                    let all = try JSONDecoder().decode([FriendCard].self, from: bytes)
                    root["cards"] = try JSONEncoder().encode(all.filter { $0.id != id }) as CKRecordValue
                    _ = try await db.save(root)
                }
                _ = try await db.deleteRecord(withID: share.recordID)
            }
            circles.removeAll { $0.id == circle.id }
            problem = nil
        } catch { problem = error.localizedDescription }
    }
}

struct InviteController: UIViewControllerRepresentable {
    let share: CKShare
    var report: (String?) -> Void
    func makeCoordinator() -> Delegate { Delegate(report) }
    func makeUIViewController(context: Context) -> UICloudSharingController {
        let view = UICloudSharingController(share: share, container: .default())
        view.availablePermissions = [.allowPrivate, .allowReadWrite]
        view.delegate = context.coordinator
        return view
    }
    func updateUIViewController(_ view: UICloudSharingController, context: Context) {}
    final class Delegate: NSObject, UICloudSharingControllerDelegate {
        let report: (String?) -> Void
        init(_ report: @escaping (String?) -> Void) { self.report = report }
        func itemTitle(for csc: UICloudSharingController) -> String? { "Study together" }
        func cloudSharingController(_ csc: UICloudSharingController, failedToSaveShareWithError error: Error) { report(error.localizedDescription) }
        func cloudSharingControllerDidSaveShare(_ csc: UICloudSharingController) { report(nil) }
        func cloudSharingControllerDidStopSharing(_ csc: UICloudSharingController) { report(nil) }
    }
}

struct FriendsPage: View {
    @EnvironmentObject var studio: Studio
    @EnvironmentObject var friends: CircleService
    @ObservedObject private var inbox = InvitationCenter.shared
    @State private var remove: StudyCircle?
    @State private var joining: FriendCard?
    var me: FriendCard { FriendCard(studio.data) }
    var body: some View {
        Page(title: "Friends", icon: "Friends") {
            HStack(spacing: 12) {
                Avatar(look: me.look).frame(width: 75).portrait()
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(me.name) · You").font(.round(19, .heavy))
                    Text(me.summary).foregroundStyle(Color.malt).font(.round(14))
                }
                Spacer()
            }.padding(.horizontal, 12).tile()
            if let invite = inbox.invitation {
                Text("You have a study invitation").font(.round(19, .heavy))
                Hint("Accept to share your profile, total study time and live sessions with this circle.")
                HStack {
                    Button("Dismiss") { inbox.invitation = nil }
                    Spacer()
                    Button("Join circle") {
                        Task {
                            if await friends.accept(invite) {
                                inbox.invitation = nil
                                studio.data.sharing = true
                                studio.sync()
                            }
                        }
                    }.disabled(friends.busy).foregroundStyle(Color.sea)
                }.padding()
            }
            if friends.circles.isEmpty {
                VStack(spacing: 12) {
                    Sticker("Friends", 110)
                    Text("Study together").font(.round(22, .heavy))
                    Hint("Invite a friend through iCloud. When they start focusing, join them in the same room and finish together.").multilineTextAlignment(.center)
                }.frame(maxWidth: .infinity).padding(.vertical, 12)
            }
            ForEach(friends.circles) { circle in
                VStack(alignment: .leading, spacing: 10) {
                    if circle.members.isEmpty { Hint("Waiting for a friend. Open the invite to share it again.") }
                    ForEach(circle.members) { card in
                        HStack {
                            Avatar(look: card.look).frame(width: 66).portrait()
                            VStack(alignment: .leading) {
                                Text(String(card.name.prefix(24))).font(.round(18,.heavy))
                                Text(card.summary).font(.round(14)).foregroundStyle(Color.malt)
                            }
                        }
                        if let end = card.until, card.active {
                            Text("\(card.place.title) until \(end.formatted(date: .omitted, time: .shortened))").foregroundStyle(Color.sea)
                            Action(title: "Join focus", symbol: "person.2.fill", mint: true, height: 47) { joining = card }
                                .disabled(studio.data.current != nil)
                        }
                    }
                    HStack {
                        Button("Manage invite") { friends.edit = circle }.foregroundStyle(Color.sea)
                        Spacer()
                        Button("Leave") { remove = circle }.foregroundStyle(Color.rose)
                    }.font(.round(15)).padding(.vertical, 5)
                }.padding().tile()
            }
            if friends.busy { ProgressView().frame(maxWidth: .infinity) }
            if let problem = friends.problem { Hint(problem) }
            Action(title: "Add friend", symbol: "person.badge.plus") {
                Task { if await friends.invite(me) { studio.data.sharing = true } }
            }.disabled(friends.busy)
            Hint("Each invite creates a private circle. Everyone invited can see each other’s name, character, week and month totals, focus location and finish time. Task names stay private.")
        }
        .task {
            while !Task.isCancelled {
                if studio.data.sharing { await friends.refresh(me) }
                do { try await Task.sleep(for: .seconds(15)) } catch { break }
            }
        }
        .sheet(item: $friends.edit, onDismiss: { studio.sync() }) { circle in
            InviteController(share: circle.share) { problem in friends.problem = problem }
        }
        .alert(item: $joining) { friend in
            Alert(title: Text("Join \(friend.name)?"),
                  message: Text("Study \(studio.data.subject.name) together for \(clockText(friend.until?.timeIntervalSinceNow ?? 0)). Your timers run independently after you join."),
                  primaryButton: .default(Text("Start")) { studio.start(together: friend) }, secondaryButton: .cancel())
        }
        .confirmationDialog("Leave this circle?", isPresented: Binding(get: { remove != nil }, set: { if !$0 { remove = nil } }), titleVisibility: .visible) {
            if let circle = remove {
                Button("Stop sharing", role: .destructive) {
                    Task { await friends.remove(circle, user: me) }
                }
            }
        } message: { Text("If you created this circle, this will end sharing for everyone in it.") }
    }
}
