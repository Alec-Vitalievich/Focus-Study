import SwiftUI
import DeviceActivity
import FamilyControls
import ManagedSettings

enum Edition {
    /// The BariStore download can’t use Screen Time or iCloud, so it leaves out app block and friends.
    static let community: Bool = {
        #if COMMUNITY_IPA
        true
        #else
        false
        #endif
    }()
}

enum Blocker {
    static var supported: Bool {
        #if targetEnvironment(simulator) || COMMUNITY_IPA
        false
        #else
        true
        #endif
    }
    static var authorized: Bool {
        guard supported else { return false }
        let status = AuthorizationCenter.shared.authorizationStatus
        if #available(iOS 26.4, *), status == .approvedWithDataAccess { return true }
        return status == .approved
    }
    static var selection: FamilyActivitySelection {
        get {
            guard let bytes = UserDefaults.standard.data(forKey: "blockList"),
                  let value = try? PropertyListDecoder().decode(FamilyActivitySelection.self, from: bytes) else {
                return FamilyActivitySelection()
            }
            return value
        }
        set { UserDefaults.standard.set(try? PropertyListEncoder().encode(newValue), forKey: "blockList") }
    }
    static func count(_ s: FamilyActivitySelection) -> Int {
        s.applicationTokens.count + s.categoryTokens.count + s.webDomainTokens.count
    }
    struct SetupError: LocalizedError {
        var errorDescription: String? { "Check Screen Time access and select apps in App block. You can also turn blocking off to start a regular session." }
    }
    static func enable(until end: Date) throws {
        guard authorized, let group = PetalShield.group else { throw SetupError() }
        let list = selection
        guard count(list) > 0, end > Date() else { throw SetupError() }
        clear()
        let monitor = DeviceActivityName("Petal-" + UUID().uuidString)
        let parts: Set<Calendar.Component> = [.year,.month,.day,.hour,.minute,.second]
        // DeviceActivity requires a 15-minute interval. Backdate the start for shorter
        // timers so the extension still gets the actual end, including after a resume.
        let start = min(Date().addingTimeInterval(-2), end.addingTimeInterval(-960))
        let stop = Date(timeIntervalSince1970: ceil(end.timeIntervalSince1970))
        let schedule = DeviceActivitySchedule(intervalStart: Calendar.current.dateComponents(parts, from: start),
                                              intervalEnd: Calendar.current.dateComponents(parts, from: stop), repeats: false)
        try DeviceActivityCenter().startMonitoring(monitor, during: schedule)
        group.set(monitor.rawValue, forKey: PetalShield.key)
        PetalShield.settings.shield.applications = list.applicationTokens.isEmpty ? nil : list.applicationTokens
        PetalShield.settings.shield.applicationCategories = list.categoryTokens.isEmpty ? nil : .specific(list.categoryTokens)
        PetalShield.settings.shield.webDomainCategories = list.categoryTokens.isEmpty ? nil : .specific(list.categoryTokens)
        PetalShield.settings.shield.webDomains = list.webDomainTokens.isEmpty ? nil : list.webDomainTokens
        if Date() >= end { clear(); throw SetupError() }
    }
    static func clear() {
        guard supported else { return }
        if let group = PetalShield.group, let id = group.string(forKey: PetalShield.key) {
            group.removeObject(forKey: PetalShield.key)
            PetalShield.settings.clearAllSettings()
            DeviceActivityCenter().stopMonitoring([.init(id)])
        }
    }
}

struct BlockingPage: View {
    @EnvironmentObject var studio: Studio
    @Environment(\.dismiss) var dismiss
    @State private var selection = Blocker.selection
    @State private var picking = false
    @State private var error: String?
    @State private var loading = false
    var body: some View {
        Page(title: "App block", icon: "coin") {
            VStack(spacing: 12) {
                Image(systemName: "shield.lefthalf.filled").font(.system(size: 38)).foregroundStyle(Color.sea)
                Text("Earn 50% more coins").font(.round(20, .heavy))
                Hint("Shield selected apps, websites or categories during focus time. Earn 3 coins per minute instead of 2. Pausing or ending a session lifts the block.").multilineTextAlignment(.center)
            }.padding(20).frame(maxWidth: .infinity).tile()
            if !Blocker.supported {
                Hint("Screen Time needs a physical iPhone or iPad. Regular focus sessions and rewards work in Simulator.")
            } else {
                if Blocker.count(selection) > 0 {
                    Text("\(Blocker.count(selection)) selected").font(.round(18))
                    ForEach(Array(selection.applicationTokens), id: \.self) { token in Label(token) }
                    ForEach(Array(selection.categoryTokens), id: \.self) { token in Label(token) }
                    ForEach(Array(selection.webDomainTokens), id: \.self) { token in Label(token) }
                }
                if let error { Text(error).foregroundStyle(Color.rose) }
                Button {
                    Task { @MainActor in
                        loading = true
                        defer { loading = false }
                        do {
                            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
                            picking = true
                            error = nil
                        } catch { self.error = error.localizedDescription }
                    }
                } label: {
                    Label("Choose apps", systemImage: "plus.circle.fill").frame(maxWidth: .infinity).padding().tile()
                }.disabled(loading)
                Action(title: "Use app block", symbol: "shield.fill", mint: true) {
                    guard Blocker.authorized else { error = "Choose apps to approve Screen Time first."; return }
                    Blocker.selection = selection
                    studio.data.blocking = true
                    dismiss()
                }.disabled(Blocker.count(selection) == 0)
            }
            if studio.data.blocking {
                Button("Turn off app block") { studio.data.blocking = false; dismiss() }
                    .foregroundStyle(Color.rose).frame(maxWidth: .infinity).padding()
            }
        }.familyActivityPicker(isPresented: $picking, selection: $selection)
    }
}
