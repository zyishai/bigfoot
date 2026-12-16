/// Decides which apps are due an alert.
///
/// An app gets one alert when it goes over the limit. It can get another only after
/// dropping back under the limit, and never sooner than `minimumGap` after the last one.
public struct AlertGate {
    public static let minimumGap = Duration.seconds(3600)

    private var alreadyAlerted: Set<String> = []
    private var recentAlerts: [String: ContinuousClock.Instant] = [:]

    public init() {}

    public mutating func appsToAlert(
        among appsOverLimit: [AppUsage],
        at now: ContinuousClock.Instant = .now
    ) -> [AppUsage] {
        alreadyAlerted.formIntersection(appsOverLimit.map(\.name))
        recentAlerts = recentAlerts.filter { now - $0.value < Self.minimumGap }

        let due = appsOverLimit.filter { !alreadyAlerted.contains($0.name) && recentAlerts[$0.name] == nil }
        for app in due {
            alreadyAlerted.insert(app.name)
            recentAlerts[app.name] = now
        }
        return due
    }
}
