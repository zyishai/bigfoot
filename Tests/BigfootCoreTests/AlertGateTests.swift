import Testing
@testable import BigfootCore

private let safari = AppUsage(name: "Safari", bytes: 9)
private let xcode = AppUsage(name: "Xcode", bytes: 8)

/// Feeds the gate one check every 10 minutes and returns the minutes at which Safari was alerted.
private func alertMinutes(checks: Int, isOver: (Int) -> Bool) -> [Int] {
    var gate = AlertGate()
    let start = ContinuousClock.now
    return (0..<checks).compactMap { check in
        let minute = check * 10
        let alerts = gate.appsToAlert(among: isOver(check) ? [safari] : [], at: start + .seconds(minute * 60))
        return alerts.isEmpty ? nil : minute
    }
}

@Test func alertsOnceWhileAnAppStaysOver() {
    #expect(alertMinutes(checks: 7 * 144) { _ in true } == [0])
}

@Test func alertsAgainAfterDroppingUnderTheLimit() {
    #expect(alertMinutes(checks: 13) { $0 != 11 } == [0, 120])
}

@Test func capsAnAppHoveringAroundTheLimitAtOneAlertPerHour() {
    let minutes = alertMinutes(checks: 144) { $0.isMultiple(of: 2) }
    #expect(minutes == Array(stride(from: 0, to: 1440, by: 60)))
}

@Test func delaysRatherThanDropsAnAlertWithinTheHour() {
    #expect(alertMinutes(checks: 12) { $0 != 1 } == [0, 60])
}

@Test func tracksEachAppSeparately() {
    var gate = AlertGate()
    let start = ContinuousClock.now
    #expect(gate.appsToAlert(among: [safari], at: start) == [safari])
    #expect(gate.appsToAlert(among: [safari, xcode], at: start + .seconds(600)) == [xcode])
}
