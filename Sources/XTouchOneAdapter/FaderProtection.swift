import SurfaceFeedbackPlanning

/// CC 70 has 127 intervals over 100 mm. Ignore one step in either direction,
/// and require one additional step to reverse the last accepted movement.
struct FaderProtection: Sendable {
    private static let deadband = 1
    private static let reversalBand = 2

    private var acceptedTarget: Int?
    private var direction = 0
    private var pending: (reference: UInt64, direction: Int, cancelled: Bool)?
    private var lastAttempt: (callerTime: Double, clockTime: ContinuousClock.Instant)?

    func suppression(for target: Int, observed: Int?) -> XTouchOneRecallSuppression? {
        if acceptedTarget == target { return .duplicateTarget }
        if let observed, abs(target - observed) <= Self.deadband { return .withinDeadband }
        guard let acceptedTarget else { return nil }
        let delta = target - acceptedTarget
        if abs(delta) <= Self.deadband { return .withinDeadband }
        if delta * direction < 0, abs(delta) <= Self.reversalBand { return .withinHysteresis }
        return nil
    }

    func refusal(at instant: Double?, rateHz: Int) -> XTouchOneRecallRefusal? {
        if pending != nil { return .recallPending }
        let interval = 1 / Double(rateHz)
        if let lastAttempt {
            if let instant {
                if instant < lastAttempt.callerTime + interval { return .rateLimited }
            } else if ContinuousClock.now - lastAttempt.clockTime < .seconds(interval) {
                return .rateLimited
            }
        }
        return nil
    }

    mutating func issue(reference: UInt64, target: Int, observed: Int?) {
        let start = acceptedTarget ?? observed ?? target
        pending = (reference, (target - start).signum(), false)
    }

    mutating func touchBegan() {
        acceptedTarget = nil
        direction = 0
        pending?.cancelled = true
    }

    func isActive(_ reference: UInt64) -> Bool {
        pending?.reference == reference && pending?.cancelled == false
    }

    mutating func complete(reference: UInt64, target: Int, result: FeedbackAttemptResult, at instant: Double) {
        guard let pending, pending.reference == reference else { return }
        self.pending = nil
        guard result.hasTransportAttempt else { return }
        lastAttempt = (instant, .now)
        if result.successfulSend && !pending.cancelled {
            acceptedTarget = target
            direction = pending.direction
        } else {
            acceptedTarget = nil
            direction = 0
        }
    }
}
