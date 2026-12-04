import AgentPlugin
import SurfaceDeviceContracts
import SurfaceFeedbackPlanning
import SurfacePluginContracts
import XTouchOneAdapter
import XTouchOneSimulator

public enum XTouchOnePanelAction: Equatable, Sendable {
    case button(UInt8, pressed: Bool)
    case footSwitch(pressed: Bool)
    case touch(Bool)
    case fader(UInt8)
    case encoder(clockwise: Bool)
    case encoderPosition(UInt8)
    case jog(clockwise: Bool)
}

/// The app's state behind the panel: one session, the display state to draw, and a short log.
/// It is a value with injected time. The mock link plays the device from the documentation model;
/// the hardware link only reflects what a transport delivers and accepts.
public struct XTouchOneConsole: Sendable {
    public enum Link: Equatable, Sendable { case mock, hardware }

    public struct Entry: Identifiable, Equatable, Sendable {
        public enum Kind: String, Equatable, Sendable { case input, output, note }
        public let id: Int
        public let at: Double
        public let generation: UInt64
        public let kind: Kind
        public let bytes: [UInt8]
        public let text: String
        public let result: FeedbackAttemptResult?
        public let connection: Bool?
    }

    public static let logLimit = 200
    /// Placeholder for hardware display traffic until the real transport budget is measured.
    public static let hardwareDisplayRate = FeedbackQueueRate.bucket(perSecond: 50, burst: 10, failureCooldown: 1)
    static let mockRoute = try! XTouchOneRoute(inputID: "mock-in", outputID: "mock-out", transportOrigin: .localVirtual)

    public let link: Link
    public private(set) var session: XTouchOneSession
    /// Mock: the model device. Hardware: the last accepted sends, which is sent evidence and not what the device shows.
    public private(set) var shown: XTouchOneSimulatedDevice
    public private(set) var pressed: Set<String> = []
    public private(set) var jogTicks = 0
    public private(set) var jogStep = 0
    public private(set) var jogDisplayLinked = false
    public private(set) var encoderTicks = 0
    /// The mock fader's physical position. The hardware link has no such knowledge.
    public private(set) var mockFader: UInt8 = 0
    public private(set) var faderTarget: UInt8
    /// An accepted motor command awaiting a position report in this connection generation.
    public private(set) var sentFaderTarget: UInt8?
    public private(set) var log: [Entry] = []
    public var workspace: XTouchOneWorkspace
    public private(set) var agents: AgentPlugin?
    /// Local demonstration: keys toggle their lights, the encoder drives the ring, the fader the meter and LCD,
    /// the jog wheel the counter. Every change goes through the normal display path.
    public var demoLinks: Bool
    private var nextEntry = 0
    private var lit: Set<UInt8> = []
    private var ring = 0

    public init(
        link: Link, profile: XTouchOneMIDIProfile, displayRate: FeedbackQueueRate,
        outputPolicy: XTouchOneOutputPolicy, mechanismPolicy: XTouchOneMechanismPolicy,
        demoLinks: Bool = true, workspace: XTouchOneWorkspace? = nil, faderTarget: UInt8 = 64,
        faderRateHz: Int = 10
    ) throws {
        self.link = link
        self.demoLinks = demoLinks
        self.faderTarget = min(faderTarget, 127)
        self.workspace = try workspace ?? XTouchOneWorkspace()
        session = try XTouchOneSession(
            source: link == .mock ? .simulation : .hardware, profile: profile,
            displayRate: displayRate, outputPolicy: outputPolicy,
            mechanismPolicy: mechanismPolicy, faderRateHz: faderRateHz)
        session.grantDisplay(to: .local)
        shown = XTouchOneSimulatedDevice(mode: profile.mode, channel: profile.channel)
        if link == .mock { try session.attach(Self.mockRoute) }
    }

    public var faderPosition: UInt8? {
        if link == .mock { return mockFader }
        guard case .number(let value)? = (try? session.observation(of: .faderPosition, at: 0))?.value else {
            return nil
        }
        return UInt8(value)
    }

    public var faderGhostPosition: UInt8? {
        guard link == .hardware, faderPosition != faderTarget else { return nil }
        return faderTarget
    }

    public var faderTouched: Bool? {
        guard case .flag(let value)? = (try? session.observation(of: .faderContact, at: 0))?.value else { return nil }
        return value
    }

    public mutating func setFaderTarget(_ position: UInt8) { faderTarget = min(position, 127) }

    // MARK: Connection (hardware link)

    public mutating func attach(_ route: XTouchOneRoute, at: Double) throws {
        let change = try session.attach(route)
        if change.startedNewGeneration {
            resetGeneration(at: at, connected: true, "connected, generation \(change.generation)")
        }
    }

    public mutating func detach(at: Double) throws {
        let change = try session.detach()
        if change.startedNewGeneration { resetGeneration(at: at, connected: false, "disconnected") }
    }

    private mutating func resetGeneration(at: Double, connected: Bool, _ text: String) {
        pressed.removeAll()
        lit.removeAll()
        jogDisplayLinked = false
        sentFaderTarget = nil
        workspace.endInputGroup()
        if link == .hardware {
            shown = XTouchOneSimulatedDevice(mode: session.profile.mode, channel: session.profile.channel)
        }
        append(.note, [], text, at, connection: connected)
    }

    // MARK: Input

    /// A gesture on the drawn panel. Only the mock link turns it into device bytes.
    public mutating func operate(_ action: XTouchOnePanelAction, at: Double) throws {
        guard link == .mock else { return }
        let bytes: [UInt8]
        switch action {
        case .button(let address, let isPressed): bytes = shown.setButton(address, pressed: isPressed)
        case .footSwitch(let isPressed): bytes = shown.setFootSwitch(pressed: isPressed)
        case .touch(let touched): bytes = shown.setFaderTouched(touched)
        case .fader(let position): bytes = shown.moveFader(to: position)
        case .encoder(let clockwise): bytes = shown.turnEncoder(clockwise: clockwise)
        case .encoderPosition(let position): bytes = shown.setEncoder(to: position)
        case .jog(let clockwise): bytes = shown.turnJog(clockwise: clockwise)
        }
        if !bytes.isEmpty { try receive(bytes, at: at) }
    }

    /// One framed message from the device, mock or real.
    public mutating func receive(_ message: [UInt8], at: Double) throws {
        let previousPosition = faderPosition
        switch try session.receive(message, at: at) {
        case .ignored(let reason):
            append(.input, message, "\(reason)", at)
        case .event(let event):
            append(.input, message, "\(event.elementID) \(event.kind.rawValue) \(Self.describe(event.value))", at)
            let newPress = event.kind != .press || !pressed.contains(event.elementID)
            switch (event.kind, event.value) {
            case (.press, _):
                pressed.insert(event.elementID)
                if jogDisplayLinked, event.elementID == "button.22" { try resetJog(at: at, updateDisplay: true) }
            case (.release, _): pressed.remove(event.elementID)
            case (.relative, .number(let delta)):
                if event.elementID == "jog" {
                    jogStep = Int(delta)
                    jogTicks += jogStep
                    if jogDisplayLinked { try request(jogDisplay, at: at) }
                } else {
                    encoderTicks += Int(delta)
                }
            case (.absolute, .number(let value)) where event.elementID == "encoder.turn": encoderTicks = Int(value)
            case (.absolute, .number(let value)) where event.elementID == "fader":
                let position = UInt8(value)
                sentFaderTarget = nil
                if link == .mock { mockFader = position }
                // An unknown position gets a baseline. A repeated sample or just touching
                // the fader must not erase a target chosen in the software.
                if let previousPosition, previousPosition != position, link == .mock || faderTouched == true {
                    setFaderTarget(position)
                }
            default: break
            }
            if demoLinks { try demonstrate(event, at: at) }
            if event.kind == .contactEnded { workspace.endInputGroup() }
            if newPress, event.elementID != "fader" || link == .mock || faderTouched == true {
                if let slot = try workspace.receive(event), agents != nil {
                    try invokeAgent(slot, origin: link == .mock ? .interface : .hardware, at: at)
                }
            }
        }
    }

    public mutating func startAgents(at: Double) throws {
        guard agents == nil else { return }
        var plugin = try AgentPlugin(approvalPolicy: .interfaceOnly, at: at)
        _ = try plugin.handle(.start, at: at)
        agents = plugin
    }

    public mutating func stopAgents(at: Double) throws {
        guard var plugin = agents else { return }
        let update = try plugin.handle(.stop, at: at)
        agents = nil
        try presentAgents(update, at: at)
    }

    public mutating func invokeAgent(_ slot: Int, origin: InputOrigin = .interface, at: Double) throws {
        guard var plugin = agents else { throw PluginError(code: .stopped) }
        let action = ActionReference(pluginID: AgentPlugin.pluginID, actionID: AgentPlugin.primaryActionID, index: slot)
        let update = try plugin.handle(.invoke(action, origin: origin), at: at)
        agents = plugin
        try presentAgents(update, at: at)
    }

    public mutating func interruptAgent(_ slot: Int, at: Double) throws {
        guard var plugin = agents else { throw PluginError(code: .stopped) }
        let update = try plugin.interrupt(slot, at: at)
        agents = plugin
        try presentAgents(update, at: at)
    }

    public mutating func advanceAgents(at: Double) throws {
        guard var plugin = agents else { return }
        let update = try plugin.handle(.advance, at: at)
        agents = plugin
        try presentAgents(update, at: at)
    }

    private mutating func presentAgents(_ update: PluginUpdate, at: Double) throws {
        guard !update.events.isEmpty else { return }
        guard session.isConnected, session.outputPolicy == .write else { return }
        for (control, binding) in workspace.configuration.bindings.sorted(by: { $0.key < $1.key }) {
            guard case .agent(let slot) = binding, control.hasPrefix("button."),
                let address = UInt8(control.dropFirst(7)), let button = XTouchOneButton(rawValue: address),
                let semantic = update.indicators[AgentPlugin.indicatorID(for: slot)]?.semantic
            else { continue }
            let state: XTouchOneButtonLED = semantic == .active ? .on : semantic == .attention ? .flash : .off
            try request(.buttonLED(button, state), at: at)
        }
    }

    /// Apply software parameter feedback to the bound encoder. A fader target is never emitted here.
    public mutating func repaintParameterFeedback(at: Double) throws {
        guard session.isConnected, session.outputPolicy == .write,
            case .parameter(let id) = workspace.configuration.bindings["encoder.turn"],
            let definition = workspace.definition(id), let value = workspace.values[id]
        else { return }
        let position = UInt8((try definition.normalized(value) * 127).rounded())
        try request(.encoderRing(position), at: at)
    }

    private mutating func demonstrate(_ event: DeviceInputEvent, at: Double) throws {
        switch (event.elementID, event.kind, event.value) {
        case (let id, .press, _) where id.hasPrefix("button."):
            guard let address = UInt8(id.dropFirst(7)), let button = XTouchOneButton(rawValue: address) else { return }
            if lit.remove(address) == nil { lit.insert(address) }
            try request(.buttonLED(button, lit.contains(address) ? .on : .off), at: at)
        case ("encoder.turn", .absolute, .number(let value)):
            try request(.encoderRing(UInt8(value)), at: at)
        case ("encoder.turn", .relative, .number(let delta)):
            ring = min(127, max(0, ring + Int(delta) * 5))
            try request(.encoderRing(UInt8(ring)), at: at)
        case ("fader", .absolute, .number(let value)):
            try request(.meter(UInt8(value)), at: at)
            try request(
                .lcd(upper: "Fader", lower: String(Int(value)), color: .cyan, invertUpper: true, invertLower: false),
                at: at)
        case ("jog", .relative, _) where !jogDisplayLinked:
            try request(XTouchOneSegmentFont.display(assignment: "Jo", counter: String(jogTicks)), at: at)
        default: break
        }
    }

    // MARK: Output

    private var jogDisplay: XTouchOneDisplay {
        let step = jogStep < 0 ? String(jogStep) : " \(jogStep)"
        return XTouchOneSegmentFont.display(assignment: step, counter: String(jogTicks))
    }

    public mutating func setJogDisplayLinked(_ linked: Bool, at: Double) throws {
        guard linked else {
            jogDisplayLinked = false
            return
        }
        if case .refused = try request(jogDisplay, at: at) { return }
        jogDisplayLinked = true
    }

    public mutating func resetJog(at: Double, updateDisplay: Bool) throws {
        jogTicks = 0
        jogStep = 0
        if updateDisplay { try setJogDisplayLinked(true, at: at) }
    }

    /// Queues a local repaint. A refusal is logged and returned.
    @discardableResult
    public mutating func request(_ display: XTouchOneDisplay, at: Double) throws -> XTouchOneRepaintOutcome {
        let outcome = try session.requestDisplay(display, origin: .local)
        if case .refused(let refusal) = outcome { note("display \(display.targetID) refused: \(refusal)", at: at) }
        return outcome
    }

    public mutating func withdrawDisplay() { session.withdrawDisplay(from: .local) }

    /// Sends what the rate allows. `write` is the transport; the mock link delivers to its model device.
    public mutating func pump(at: Double, write: (([UInt8]) -> FeedbackAttemptResult)? = nil) throws {
        for send in try session.drainDisplay(at: at) { try deliver(send, at: at, write: write) }
    }

    public mutating func confirmInitialFaderRelease(generation: UInt64) -> Bool {
        session.confirmInitialFaderRelease(generation: generation)
    }

    /// The explicit local recall. Refusals are logged and returned.
    @discardableResult
    public mutating func recallFader(
        to position: UInt8, at: Double,
        write: (([UInt8]) -> FeedbackAttemptResult)? = nil
    ) throws -> XTouchOneRecallOutcome {
        let outcome = try session.recallFader(to: position, at: at)
        switch outcome {
        case .suppressed(let reason): note("recall suppressed: \(reason.rawValue)", at: at)
        case .refused(let refusal): note("recall refused: \(refusal)", at: at)
        case .send(let send):
            let receipt = try deliver(send, at: at, write: write)
            if receipt.creditedToCurrentScope {
                if link == .mock { mockFader = position } else { sentFaderTarget = position }
            } else if receipt.fact.result.hasTransportAttempt {
                sentFaderTarget = nil
            }
        }
        return outcome
    }

    @discardableResult
    private mutating func deliver(
        _ send: XTouchOneSend, at: Double,
        write: (([UInt8]) -> FeedbackAttemptResult)?
    ) throws -> XTouchOneReceipt {
        let result: FeedbackAttemptResult
        if case .rejected(let rejection) = session.preflight(send) {
            result = .notAttempted(reason: "\(rejection)")
        } else if link == .mock {
            result = .accepted
        } else {
            result = write?(send.bytes) ?? .notAttempted(reason: "no transport")
        }
        let receipt = try session.complete(send, result: result, at: at)
        if result.successfulSend { shown.receive(send.bytes) }
        append(.output, send.bytes, "\(send.targetID) \(result)", at, result: result)
        return receipt
    }

    public mutating func note(_ text: String, at: Double) { append(.note, [], text, at) }

    private mutating func append(
        _ kind: Entry.Kind, _ bytes: [UInt8], _ text: String, _ at: Double,
        result: FeedbackAttemptResult? = nil, connection: Bool? = nil
    ) {
        nextEntry += 1
        log.append(
            Entry(
                id: nextEntry, at: at, generation: session.generation, kind: kind, bytes: bytes, text: text,
                result: result, connection: connection))
        if log.count > Self.logLimit { log.removeFirst(log.count - Self.logLimit) }
    }

    private static func describe(_ value: DeviceValue) -> String {
        switch value {
        case .number(let number): String(Int(number))
        case .flag(let flag): String(flag)
        case .text(let text): text
        case .none: ""
        }
    }
}
