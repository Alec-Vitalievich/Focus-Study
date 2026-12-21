import DeviceActivity
import ManagedSettings
import Foundation

enum PetalShield {
    static let settings = ManagedSettingsStore(named: .init("PetalFocus"))
    static let key = "activeShield"
    static var group: UserDefaults? {
        guard let id = Bundle.main.bundleIdentifier else { return nil }
        let suite = "group." + (id.hasSuffix(".Monitor") ? String(id.dropLast(8)) : id)
        guard FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: suite) != nil else { return nil }
        return UserDefaults(suiteName: suite)
    }
    static func end(_ name: DeviceActivityName) {
        // A delayed callback for yesterday's timer must never clear a new session.
        guard group?.string(forKey: key) == name.rawValue else { return }
        settings.clearAllSettings()
        group?.removeObject(forKey: key)
    }
}
