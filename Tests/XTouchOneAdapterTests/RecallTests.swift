import SurfaceDeviceContracts
import SurfaceFeedbackPlanning
import Testing
import XTouchOneAdapter

private let route = try! XTouchOneRoute(inputID: "in", outputID: "out", transportOrigin: .localVirtual)

private func makeSession(
    output: XTouchOneOutputPolicy = .write,
    mechanism: XTouchOneMechanismPolicy = .localRecall, faderRateHz: Int = 10
) throws -> XTouchOneSession {
    var session = try XTouchOneSession(
        source: .simulation, profile: XTouchOneMIDIProfile(mode: .midi, channel: 2),
        displayRate: .unlimited, outputPolicy: output, mechanismPolicy: mechanism, faderRateHz: faderRateHz)
    try session.attach(route)
    return session
}

private func release(_ session: inout XTouchOneSession) throws {
    _ = try session.receive([0x91, 110, 127], at: 0)
    _ = try session.receive([0x91, 110, 0], at: 0)
}

struct RecallTests {
    @Test func recallIsRefusedUnlessEveryConditionHolds() throws {
        var defaults = try XTouchOneSession(
            source: .simulation, profile: XTouchOneMIDIProfile(mode: .midi, channel: 2),
            displayRate: .unlimited)
        #expect(defaults.mechanismPolicy == .disabled && defaults.outputPolicy == .observe)
        #expect(try defaults.recallFader(to: 1) == .refused(.notConnected))
        var observing = try makeSession(output: .observe)
        try release(&observing)
        #expect(try observing.recallFader(to: 1) == .refused(.observeOnly))
        var disabled = try makeSession(mechanism: .disabled)
        try release(&disabled)
        #expect(try disabled.recallFader(to: 1) == .refused(.mechanismDisabled))

        var session = try makeSession()
        #expect(try session.recallFader(to: 1) == .refused(.contactUnknown))
        _ = try session.receive([0xB1, 70, 9], at: 0)
        #expect(try session.recallFader(to: 1) == .refused(.contactUnknown), "position is not contact evidence")
        _ = try session.receive([0x91, 110, 127], at: 0)
        #expect(try session.recallFader(to: 1) == .refused(.touched))
        _ = try session.receive([0x91, 110, 0], at: 0)
        #expect(try session.recallFader(to: 128) == .refused(.invalidPosition))
        guard case .send(let send) = try session.recallFader(to: 100) else {
            Issue.record("expected a send")
            return
        }
        #expect(send.bytes == [0xB1, 70, 100] && session.preflight(send) == .permitted)
        #expect(send.plan.requiredDirections == [.mechanism] && send.plan.affectedElements == ["fader"])
        #expect(send.plan.origin == .local && send.plan.deliveryMode == .direct)
    }

    @Test func initialLocalConfirmationIsScopedAndNeverOverridesTouch() throws {
        var session = try makeSession()
        let generation = session.generation
        #expect(!session.faderRecallReady)
        let confirmed = session.confirmInitialFaderRelease(generation: generation)
        #expect(confirmed)
        #expect(session.faderRecallReady)
        #expect(try session.observation(of: .faderContact, at: 0).state == .unknown)
        guard case .send(let first) = try session.recallFader(to: 0, at: 0) else {
            Issue.record("the first program target should be permitted without a touch event")
            return
        }
        #expect(session.preflight(first) == .permitted)
        _ = try session.receive([0x91, 110, 127], at: 1)
        let confirmedWhileTouched = session.confirmInitialFaderRelease(generation: generation)
        #expect(confirmedWhileTouched)
        #expect(!session.faderRecallReady && session.preflight(first) != .permitted)
        _ = try session.receive([0x91, 110, 0], at: 2)
        #expect(session.faderRecallReady && session.preflight(first) != .permitted)
        try session.detach()
        try session.attach(route)
        let stale = session.confirmInitialFaderRelease(generation: generation)
        #expect(!stale)
        #expect(!session.faderRecallReady)
    }

    @Test func aTouchOrLifecycleChangeAfterIssueStopsTheRecallAtTheGate() throws {
        var session = try makeSession()
        try release(&session)
        guard case .send(let touchedLater) = try session.recallFader(to: 5) else {
            Issue.record("expected a send")
            return
        }
        _ = try session.receive([0x91, 110, 127], at: 1)
        #expect(session.preflight(touchedLater) == .rejected(.nativeRejected(reason: "fader-not-released")))
        _ = try session.receive([0x91, 110, 0], at: 2)
        #expect(session.preflight(touchedLater) == .rejected(.nativeRejected(reason: "recall-cancelled-by-touch")))

        try session.detach()
        try session.attach(route)
        #expect(session.preflight(touchedLater) == .rejected(.staleScope))
        #expect(try session.recallFader(to: 5) == .refused(.contactUnknown), "reconnect forgets the earlier release")
    }

    @Test func aRecallAttemptMakesTheFaderPositionUnknown() throws {
        for result in [FeedbackAttemptResult.accepted, .rejected(reason: "transport")] {
            var session = try makeSession()
            try release(&session)
            _ = try session.receive([0xB1, 70, 9], at: 0)
            guard case .send(let send) = try session.recallFader(to: 90) else {
                Issue.record("expected a send")
                return
            }
            let receipt = try session.complete(send, result: result, at: 1)
            #expect(receipt.creditedToCurrentScope == result.successfulSend)
            #expect(try session.observation(of: .faderPosition, at: 2).state == .unknown)
            #expect(try session.observation(of: .faderContact, at: 2).value == .flag(false))
            _ = try session.receive([0xB1, 70, 90], at: 3)
            #expect(try session.observation(of: .faderPosition, at: 4).value == .number(90))
        }
        var session = try makeSession()
        try release(&session)
        _ = try session.receive([0xB1, 70, 9], at: 0)
        guard case .send(let send) = try session.recallFader(to: 90) else {
            Issue.record("expected a send")
            return
        }
        _ = try session.complete(send, result: .notAttempted(reason: "gate"), at: 1)
        #expect(try session.observation(of: .faderPosition, at: 2).value == .number(9))
    }

    @Test func smallChangesAndReversalsDoNotWakeTheMotor() throws {
        var session = try makeSession()
        try release(&session)
        _ = try session.receive([0xB1, 70, 50], at: 0)
        #expect(try session.recallFader(to: 51, at: 0) == .suppressed(.withinDeadband))
        guard case .send(let up) = try session.recallFader(to: 52, at: 0) else {
            Issue.record("two steps forward should move")
            return
        }
        _ = try session.complete(up, result: .accepted, at: 0)
        _ = try session.receive([0xB1, 70, 51], at: 1)
        #expect(try session.recallFader(to: 52, at: 1) == .suppressed(.duplicateTarget))
        _ = try session.receive([0xB1, 70, 52], at: 2)
        #expect(try session.recallFader(to: 53, at: 2) == .suppressed(.withinDeadband))
        #expect(try session.recallFader(to: 50, at: 2) == .suppressed(.withinHysteresis))
        guard case .send(let down) = try session.recallFader(to: 49, at: 2) else {
            Issue.record("three steps should reverse")
            return
        }
        _ = try session.complete(down, result: .accepted, at: 2)
        #expect(try session.recallFader(to: 51, at: 3) == .suppressed(.withinHysteresis))
        _ = try session.receive([0x91, 110, 127], at: 4)
        _ = try session.receive([0xB1, 70, 90], at: 5)
        _ = try session.receive([0x91, 110, 0], at: 6)
        guard case .send = try session.recallFader(to: 49, at: 7) else {
            Issue.record("manual travel permits a fresh recall to the old target")
            return
        }
    }

    @Test func rateLimitStartsAtTheAttemptAndNeverQueuesARetry() throws {
        var session = try makeSession()
        try release(&session)
        guard case .send(let send) = try session.recallFader(to: 64, at: 0) else {
            Issue.record("expected first send")
            return
        }
        #expect(try session.recallFader(to: 80, at: 1) == .refused(.recallPending))
        _ = try session.complete(send, result: .rejected(reason: "transport"), at: 2)
        #expect(try session.recallFader(to: 64, at: 2.099) == .refused(.rateLimited))
        guard case .send(let retry) = try session.recallFader(to: 64, at: 2.1) else {
            Issue.record("a failed target can be retried after 100 ms")
            return
        }
        _ = try session.complete(retry, result: .accepted, at: 2.1)
        #expect(try session.recallFader(to: 40, at: 2.15) == .refused(.rateLimited))
        #expect(try session.drainDisplay(at: 10).isEmpty)
        try session.detach()
        try session.attach(route)
        try release(&session)
        guard case .send(let fresh) = try session.recallFader(to: 64, at: 11) else {
            Issue.record("reconnect should forget the old target")
            return
        }
        _ = try session.receive([0xB1, 70, 63], at: 11)
        #expect(session.preflight(fresh) == .rejected(.nativeRejected(reason: "withinDeadband")))
    }

    @Test func twentyHertzAllowsANewTargetAfterFiftyMilliseconds() throws {
        var session = try makeSession(faderRateHz: 20)
        try release(&session)
        guard case .send(let first) = try session.recallFader(to: 127, at: 0) else {
            Issue.record("expected first target")
            return
        }
        _ = try session.complete(first, result: .accepted, at: 0)
        #expect(try session.recallFader(to: 0, at: 0.049) == .refused(.rateLimited))
        guard case .send = try session.recallFader(to: 0, at: 0.05) else {
            Issue.record("expected a new target after 50 ms")
            return
        }
    }

    @Test func recallNeverSharesStateWithDisplayRequests() throws {
        var session = try makeSession()
        try release(&session)
        session.grantDisplay(to: .remote(client: "panel"))
        guard case .send(let recall) = try session.recallFader(to: 1) else {
            Issue.record("expected a send")
            return
        }
        _ = try session.complete(recall, result: .accepted, at: 0)
        #expect(try session.recallFader(to: 1) == .suppressed(.duplicateTarget))
        guard case .send(let again) = try session.recallFader(to: 10, at: 1) else {
            Issue.record("expected a send")
            return
        }
        #expect(again.plan.reference != recall.plan.reference)
        #expect(session.queuedDisplayTargets.isEmpty)
        session.withdrawDisplay(from: .local)
        #expect(session.preflight(again) == .permitted, "display grants do not govern the local recall")
    }
}
