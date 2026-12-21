import DeviceActivity

final class PetalMonitor: DeviceActivityMonitor {
    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        PetalShield.end(activity)
    }
}
