#if os(macOS)
import SwiftUI
import XTouchOneAdapter
import XTouchOnePanel
import XTouchOneSimulator

private func selectionStroke(_ selected: Bool, radius: CGFloat = 5) -> some View {
    RoundedRectangle(cornerRadius: radius)
        .stroke(selected ? Theme.selection : Color.black.opacity(0.5), lineWidth: selected ? 1.5 : 1)
}

/// Press, release, selection and the light menu shared by every key shape.
private struct KeyBehavior: ViewModifier {
    let model: AppModel
    let key: XTouchOnePanelKey
    @Binding var pressing: Bool

    func body(content: Content) -> some View {
        let light = model.console.shown.buttonLEDs[key.address] ?? .off
        content
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard !pressing else { return }
                        pressing = true
                        model.selection = .key(key.address)
                        model.act(.button(key.address, pressed: true))
                    }
                    .onEnded { _ in
                        pressing = false
                        model.act(.button(key.address, pressed: false))
                    }
            )
            .contextMenu {
                ForEach([("熄灭", XTouchOneButtonLED.off), ("点亮", .on), ("闪烁", .flash)], id: \.0) { name, state in
                    Button(name) { model.show(.buttonLED(key.button, state)) }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier("button.\(key.address)")
            .accessibilityLabel("B\(key.address) \(model.controlLabel(key.button.elementID)?.name ?? key.label)")
            .accessibilityValue(light == .on ? "点亮" : light == .flash ? "闪烁" : "熄灭")
            .accessibilityAddTraits(.isButton)
            .help("操作 B\(key.address) · \(key.label)")
            .opacity(model.panelOpacity(for: key.button.elementID))
    }
}

/// A translucent square cap that glows in its own colour, with the legend printed underneath.
struct KeyCell: View {
    let model: AppModel
    let key: XTouchOnePanelKey
    var size = CGSize(width: 32, height: 32)
    var corners = RectangleCornerRadii(topLeading: 7, bottomLeading: 7, bottomTrailing: 7, topTrailing: 7)
    var showsLegend = true
    @State private var pressing = false

    private var light: XTouchOneButtonLED { model.console.shown.buttonLEDs[key.address] ?? .off }
    private var lit: Bool { light == .on || (light == .flash && model.blink) }
    private var down: Bool { pressing || model.console.pressed.contains(key.button.elementID) }

    var body: some View {
        let color = Theme.led(key.light)
        let label = model.controlLabel(key.button.elementID)
        let cap = UnevenRoundedRectangle(cornerRadii: corners)
        let selected = model.selection == .key(key.address)
        VStack(spacing: 2) {
            cap.fill(Color(white: 0.095))
                .overlay {
                    cap.fill(
                        lit
                            ? AnyShapeStyle(
                                RadialGradient(
                                    colors: [.white, color], center: .center, startRadius: 1, endRadius: 17))
                            : AnyShapeStyle(
                                LinearGradient(
                                    colors: [Color(white: 0.60), Color(white: 0.49)], startPoint: .top,
                                    endPoint: .bottom))
                    )
                    .overlay { cap.strokeBorder(lit ? color : Color(white: 0.64), lineWidth: 0.6) }
                    .shadow(color: lit ? color.opacity(0.85) : .black.opacity(0.8), radius: lit ? 4 : 1)
                    .padding(3.5)
                }
                .overlay {
                    cap.strokeBorder(selected ? Theme.selection : Color(white: 0.22), lineWidth: selected ? 1.5 : 1)
                }
                .overlay(alignment: .bottomLeading) {
                    if let tag = label?.color { Circle().fill(tag.color).frame(width: 5, height: 5).padding(5) }
                }
                .overlay(alignment: .bottomTrailing) {
                    if model.showAddresses {
                        Text("\(key.address)").font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.black.opacity(0.7)).padding(.trailing, 6.5).padding(.bottom, 5.5)
                    }
                }
                .frame(width: size.width, height: size.height)
                .brightness(down ? -0.16 : 0)
                .scaleEffect(down ? 0.94 : 1)
            if showsLegend {
                Text(label?.name ?? key.label).font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(Color(white: 0.68))
                    .lineLimit(1).frame(width: 48, height: 9)
            }
        }
        .modifier(KeyBehavior(model: model, key: key, pressing: $pressing))
    }
}

/// The wide dark transport keys, lit through their symbol.
struct TransportKey: View {
    let model: AppModel
    let key: XTouchOnePanelKey
    let symbol: String
    @State private var pressing = false

    var body: some View {
        let light = model.console.shown.buttonLEDs[key.address] ?? .off
        let lit = light == .on || (light == .flash && model.blink)
        let down = pressing || model.console.pressed.contains(key.button.elementID)
        let color = Theme.led(key.light)
        let cap = RoundedRectangle(cornerRadius: 7)
        cap.fill(Color(white: 0.085))
            .overlay {
                cap.fill(
                    LinearGradient(
                        colors: [Color(white: 0.19), Color(white: 0.15), Color(white: 0.18)],
                        startPoint: .top, endPoint: .bottom)
                )
                .overlay { cap.strokeBorder(Color(white: 0.25), lineWidth: 0.7) }
                .padding(4)
            }
            .overlay {
                Image(systemName: symbol).font(.system(size: 12, weight: .bold))
                    .foregroundStyle(lit ? color : Color(white: 0.38))
                    .shadow(color: lit ? color.opacity(0.9) : .clear, radius: 5)
            }
            .overlay { selectionStroke(model.selection == .key(key.address), radius: 7) }
            .overlay(alignment: .bottomTrailing) {
                if model.showAddresses {
                    Text("\(key.address)").font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Color(white: 0.6)).padding(5)
                }
            }
            .frame(width: 61, height: 39)
            .brightness(down ? 0.12 : 0)
            .scaleEffect(down ? 0.96 : 1)
            .modifier(KeyBehavior(model: model, key: key, pressing: $pressing))
    }
}

struct BankView: View {
    let model: AppModel

    var body: some View {
        let keys = XTouchOnePanelLayout.keys(in: .bank)
        VStack(spacing: 0) {
            legend("FADER BANK")
            pair(keys[0], keys[1])
            legend("CHANNEL")
            pair(keys[2], keys[3])
        }
    }

    private func legend(_ text: String) -> some View {
        Text(text).font(.system(size: 8, weight: .bold)).tracking(0.45)
            .foregroundStyle(Color(white: 0.67)).frame(height: 11)
    }

    private func pair(_ left: XTouchOnePanelKey, _ right: XTouchOnePanelKey) -> some View {
        let size = CGSize(width: 36, height: 34)
        return HStack(spacing: 0) {
            panelArrow("left")
            KeyCell(model: model, key: left, size: size, corners: .leftKey, showsLegend: false)
            Spacer().frame(width: 17)
            KeyCell(model: model, key: right, size: size, corners: .rightKey, showsLegend: false)
            panelArrow("right")
        }
    }
}

struct NavigationCluster: View {
    let model: AppModel

    var body: some View {
        let keys = XTouchOnePanelLayout.keys(in: .navigation)
        let size = CGSize(width: 35, height: 35)
        ZStack {
            Circle().strokeBorder(Color(white: 0.54), lineWidth: 1.2).frame(width: 88, height: 88)
                .allowsHitTesting(false)
            VStack(spacing: 0) {
                panelArrow("up")
                KeyCell(model: model, key: keys[0], size: size, corners: .upKey, showsLegend: false)
                HStack(spacing: 0) {
                    panelArrow("left")
                    KeyCell(model: model, key: keys[1], size: size, corners: .leftKey, showsLegend: false)
                    Spacer().frame(width: 6)
                    KeyCell(model: model, key: keys[2], size: size, showsLegend: false)
                    Spacer().frame(width: 6)
                    KeyCell(model: model, key: keys[3], size: size, corners: .rightKey, showsLegend: false)
                    panelArrow("right")
                }
                KeyCell(model: model, key: keys[4], size: size, corners: .downKey, showsLegend: false)
                panelArrow("down")
            }
            Image(systemName: "magnifyingglass").font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color(white: 0.55)).offset(x: 29, y: -30)
                .allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}

private func panelArrow(_ direction: String) -> some View {
    Image(systemName: "arrowtriangle.\(direction).fill").font(.system(size: 7))
        .foregroundStyle(Color(white: 0.65)).frame(width: 10, height: 10)
        .allowsHitTesting(false).accessibilityHidden(true)
}

extension RectangleCornerRadii {
    fileprivate static let leftKey = Self(topLeading: 15, bottomLeading: 15, bottomTrailing: 6, topTrailing: 6)
    fileprivate static let rightKey = Self(topLeading: 6, bottomLeading: 6, bottomTrailing: 15, topTrailing: 15)
    fileprivate static let upKey = Self(topLeading: 15, bottomLeading: 6, bottomTrailing: 6, topTrailing: 15)
    fileprivate static let downKey = Self(topLeading: 6, bottomLeading: 15, bottomTrailing: 15, topTrailing: 6)
}

/// Twelve seven-segment digits with dots, drawn from the masks last sent, with the printed legends:
/// two assignment digits, then the 3 + 2 + 2 + 3 counter fields.
struct SegmentDisplayView: View {
    let model: AppModel
    private static let assignmentWidth: CGFloat = 56
    private static let counterWidth: CGFloat = 252
    private static let fields: [(upper: String, lower: String, width: CGFloat)] = [
        ("HOURS", "BARS", 78), ("MINUTES", "BEATS", 38), ("SECONDS", "SUB DIVISION", 58), ("FRAMES", "TICKS", 75),
    ]

    var body: some View {
        let assignmentEnd = XTouchOneSegmentFont.assignmentDigits
        HStack(spacing: 0) {
            VStack(spacing: 3) {
                Color.clear.frame(width: Self.assignmentWidth, height: 10)
                digits(0..<assignmentEnd, width: Self.assignmentWidth)
                legend("ASSIGNMENT", width: Self.assignmentWidth, printed: true)
            }
            VStack(spacing: 16) {
                legend("SOLO", width: 34)
                Capsule().fill(Color(white: 0.14)).frame(width: 6, height: 2)
                Spacer(minLength: 0)
            }
            .frame(height: 60)
            VStack(spacing: 3) {
                HStack(spacing: 1) {
                    ForEach(Self.fields, id: \.upper) { field in
                        legend(field.upper, width: field.width)
                    }
                }
                digits(assignmentEnd..<XTouchOneSegmentFont.digitCount, width: Self.counterWidth)
                HStack(spacing: 1) {
                    ForEach(Self.fields, id: \.lower) { field in
                        legend(field.lower, width: field.width, printed: true)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(white: 0.078), in: RoundedRectangle(cornerRadius: 5))
        .overlay { selectionStroke(model.selection == .segments, radius: 5) }
        .contentShape(Rectangle())
        .onTapGesture { model.selection = .segments }
        .accessibilityIdentifier("segments")
    }

    private func legend(_ text: String, width: CGFloat, printed: Bool = false) -> some View {
        Text(text).font(.system(size: 7.2, weight: .bold)).tracking(0.1).lineLimit(1)
            .foregroundStyle(Color(white: printed ? 0.11 : 0.46))
            .frame(width: width, height: printed ? 11 : 10)
            .background(printed ? Color(white: 0.49) : .clear, in: RoundedRectangle(cornerRadius: 2))
    }

    private func digits(_ range: Range<Int>, width: CGFloat) -> some View {
        let device = model.console.shown
        let masks = device.segments ?? Array(repeating: 0, count: XTouchOneSegmentFont.digitCount)
        let dots = device.segmentDots ?? [0, 0]
        return HStack(spacing: 0) {
            ForEach(range, id: \.self) { index in
                let dot = index < 7 ? dots[0] >> UInt8(index) & 1 : dots[1] >> UInt8(index - 7) & 1
                SegmentDigit(mask: masks[index], dot: dot == 1)
                    .frame(width: 19, height: 24)
                    .frame(width: (width - 6) / CGFloat(range.count))
            }
        }
        .frame(width: width, height: 32)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.11, green: 0.065, blue: 0.012),
                    Color(red: 0.20, green: 0.12, blue: 0.024), Color(red: 0.13, green: 0.074, blue: 0.010),
                ],
                startPoint: .top, endPoint: .bottom),
            in: RoundedRectangle(cornerRadius: 2)
        )
        .overlay { RoundedRectangle(cornerRadius: 2).strokeBorder(.black.opacity(0.5), lineWidth: 1) }
    }
}

struct SegmentDigit: View {
    let mask: UInt8
    let dot: Bool

    var body: some View {
        Canvas { context, size in
            let w = size.width * 0.78
            let h = size.height
            let t = max(2.5, w * 0.16)
            let half = h / 2
            let bars: [CGRect] = [
                CGRect(x: t, y: 0, width: w - 2 * t, height: t),  // a
                CGRect(x: w - t, y: t, width: t, height: half - t * 1.5),  // b
                CGRect(x: w - t, y: half + t * 0.5, width: t, height: half - t * 1.5),  // c
                CGRect(x: t, y: h - t, width: w - 2 * t, height: t),  // d
                CGRect(x: 0, y: half + t * 0.5, width: t, height: half - t * 1.5),  // e
                CGRect(x: 0, y: t, width: t, height: half - t * 1.5),  // f
                CGRect(x: t, y: half - t / 2, width: w - 2 * t, height: t),  // g
            ]
            for (bit, bar) in bars.enumerated() {
                let on = mask >> UInt8(bit) & 1 == 1
                context.fill(
                    Path(roundedRect: bar, cornerRadius: t / 2),
                    with: .color(on ? Theme.ring : Theme.ring.opacity(0.045)))
            }
            let point = CGRect(x: size.width - t, y: h - t, width: t, height: t)
            context.fill(Path(ellipseIn: point), with: .color(dot ? Theme.ring : Theme.ring.opacity(0.045)))
        }
        .transformEffect(CGAffineTransform(a: 1, b: 0, c: -0.14, d: 1, tx: 2, ty: 0))
    }
}

struct LCDView: View {
    let model: AppModel

    var body: some View {
        let lcd = model.console.shown.lcd
        let color = lcd.map { Theme.lcd($0.color) } ?? Color(white: 0.16)
        let backlight = lcd?.color == .blue ? Color(red: 0.11, green: 0.34, blue: 0.54) : color
        let lightInk = lcd?.color == .black || lcd?.color == .blue
        let ink = lightInk ? Color(white: 0.88) : Color(white: 0.06)
        VStack(spacing: 0) {
            line(lcd?.upper ?? "", inverted: lcd?.invertUpper ?? false, color: backlight, ink: ink)
            Rectangle().fill(ink.opacity(0.3)).frame(height: 0.5).background(backlight)
            line(lcd?.lower ?? "", inverted: lcd?.invertLower ?? false, color: backlight, ink: ink)
        }
        .overlay {
            LinearGradient(
                colors: [.black.opacity(0.2), .clear, .white.opacity(0.08)], startPoint: .top, endPoint: .bottom
            )
            .allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: 3))
        .overlay { selectionStroke(model.selection == .lcd, radius: 3) }
        .contentShape(Rectangle())
        .onTapGesture { model.selection = .lcd }
        .accessibilityIdentifier("lcd")
    }

    private func line(_ text: String, inverted: Bool, color: Color, ink: Color) -> some View {
        Text(text.padding(toLength: 7, withPad: " ", startingAt: 0))
            .font(.system(size: 12.5, weight: .medium, design: .monospaced))
            .foregroundStyle(inverted ? color : ink)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(inverted ? ink : color)
    }
}

/// Eight meter LEDs between the printed CLIP and SIG marks.
struct MeterView: View {
    let model: AppModel

    var body: some View {
        let lit = Int((Double(model.console.shown.meter ?? 0) / 127 * 8).rounded())
        HStack(spacing: 2) {
            VStack(alignment: .trailing) {
                Text("CLIP")
                Spacer()
                Text("SIG")
            }
            .font(.system(size: 6.5, weight: .semibold)).foregroundStyle(Color(white: 0.67))
            .padding(.vertical, 6)
            VStack(spacing: 8) {
                ForEach((0..<8).reversed(), id: \.self) { index in
                    let color: Color = index == 7 ? .red : index >= 5 ? Theme.ring : .green
                    Capsule().fill(index < lit ? color : color.opacity(0.17)).frame(width: 4, height: 10)
                        .shadow(color: index < lit ? color.opacity(0.9) : .clear, radius: 2.5)
                }
            }
            .padding(.horizontal, 3).padding(.vertical, 5)
            .background(Color(white: 0.105), in: Capsule())
        }
        .frame(height: 147)
        .overlay { if model.selection == .meter { selectionStroke(true, radius: 4).padding(-3) } }
        .contentShape(Rectangle())
        .onTapGesture { model.selection = .meter }
        .accessibilityIdentifier("meter")
    }
}

/// The push encoder in its well with a ring of thirteen LED bars. Drag up or down to turn,
/// one detent per 9 points; click without moving to push (address 0).
struct EncoderCell: View {
    let model: AppModel
    @State private var detents = 0
    @State private var pushing = false
    private var push: XTouchOnePanelKey? { XTouchOnePanelLayout.keys(in: .encoder).first }

    var body: some View {
        let ring = model.console.shown.encoderRing
        let lit = ring.map { Int((Double($0) / 127 * 12).rounded()) } ?? -1
        let down = pushing || (push.map { model.console.pressed.contains($0.button.elementID) } ?? false)
        ZStack {
            Circle().fill(Color(white: 0.155))
                .overlay { Circle().strokeBorder(Color(white: 0.08), lineWidth: 1) }
            ForEach(0..<13, id: \.self) { index in
                Capsule().fill(index <= lit ? Theme.ring : Color(white: 0.115)).frame(width: 3, height: 9)
                    .shadow(color: index <= lit ? Theme.ring.opacity(0.92) : .clear, radius: 3)
                    .offset(y: -32)
                    .rotationEffect(.degrees(-135 + 270 * Double(index) / 12))
            }
            Circle().fill(Color(white: 0.055)).frame(width: 44, height: 44)
            Circle().fill(
                RadialGradient(
                    colors: [Color(white: 0.30), Color(white: 0.13), Color(white: 0.08)],
                    center: .topLeading, startRadius: 0, endRadius: 45)
            )
            .overlay { Circle().strokeBorder(Color(white: 0.27), lineWidth: 0.6) }
            .frame(width: 38, height: 38)
            .scaleEffect(down ? 0.93 : 1)
            Capsule().fill(Color(white: 0.42)).frame(width: 2, height: 7).offset(y: -13)
                .rotationEffect(.degrees(Double(model.console.encoderTicks) * 12))
            if model.showAddresses, let push {
                Text("\(push.address)").font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color(white: 0.6))
            }
        }
        .overlay { if model.selection == .encoder { Circle().strokeBorder(Theme.selection, lineWidth: 1.5) } }
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { drag in
                    model.selection = .encoder
                    let target = Int((-drag.translation.height / 9).rounded(.towardZero))
                    if target != 0, pushing, let push {
                        pushing = false
                        model.act(.button(push.address, pressed: false))
                    }
                    if target == 0, detents == 0, !pushing, abs(drag.translation.height) < 2, let push {
                        pushing = true
                        model.act(.button(push.address, pressed: true))
                    }
                    while detents != target {
                        let clockwise = target > detents
                        detents += clockwise ? 1 : -1
                        model.act(.encoder(clockwise: clockwise))
                    }
                }
                .onEnded { _ in
                    if pushing, let push { model.act(.button(push.address, pressed: false)) }
                    pushing = false
                    detents = 0
                }
        )
        .help("上下拖动转动编码器，原地点按是按压")
        .accessibilityIdentifier("encoder")
        .accessibilityValue(ring.map { String($0) } ?? "—")
        .modifier(ControlMark(model: model, id: "encoder.turn"))
    }
}

/// The jog wheel with its illuminated ring and finger dimple: drag around the centre, one tick per 12 degrees.
struct JogCell: View {
    let model: AppModel
    @State private var lastAngle: Double?
    @State private var carried = 0.0

    var body: some View {
        GeometryReader { geometry in
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            ZStack {
                Circle().fill(Color(white: 0.075))
                Circle().strokeBorder(Color(white: 0.16), lineWidth: 4).padding(3)
                Circle().fill(
                    AngularGradient(
                        colors: [
                            Color(white: 0.55), Color(white: 0.29), Color(white: 0.88), Color(white: 0.51),
                            Color(white: 0.97), Color(white: 0.36), Color(white: 0.55),
                        ], center: .center)
                ).padding(9)
                Circle().strokeBorder(Color(white: 0.96), lineWidth: 3.5).padding(14)
                    .shadow(color: .white.opacity(0.8), radius: 4)
                Circle().fill(
                    RadialGradient(
                        colors: [Color(white: 0.17), Color(white: 0.14), Color(white: 0.09)],
                        center: .center, startRadius: 7, endRadius: 82)
                )
                .overlay { Circle().strokeBorder(Color(white: 0.66), lineWidth: 0.7) }
                .padding(20)
                Circle().fill(
                    RadialGradient(
                        colors: [Color(white: 0.25), Color(white: 0.13), Color(white: 0.095)],
                        center: UnitPoint(x: 0.53, y: 0.78), startRadius: 0, endRadius: 24)
                )
                .overlay { Circle().strokeBorder(.black.opacity(0.35), lineWidth: 1) }
                .frame(width: 42, height: 42).offset(y: -34)
                .rotationEffect(.degrees(Double(model.console.jogTicks) * 12))
            }
            .overlay { if model.selection == .jog { Circle().strokeBorder(Theme.selection, lineWidth: 1.5) } }
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 2)
                    .onChanged { drag in
                        model.selection = .jog
                        let angle = atan2(drag.location.y - center.y, drag.location.x - center.x) * 180 / .pi
                        defer { lastAngle = angle }
                        guard let lastAngle else { return }
                        var delta = angle - lastAngle
                        if delta > 180 { delta -= 360 } else if delta < -180 { delta += 360 }
                        carried += delta
                        while abs(carried) >= 12 {
                            model.act(.jog(clockwise: carried > 0))
                            carried += carried > 0 ? -12 : 12
                        }
                    }
                    .onEnded { _ in
                        lastAngle = nil
                        carried = 0
                    }
            )
            .onTapGesture { model.selection = .jog }
        }
        .help("绕圆心拖动转动拨轮")
        .accessibilityIdentifier("jog")
        .accessibilityValue("\(model.console.jogTicks)")
        .modifier(ControlMark(model: model, id: "jog"))
    }
}

/// The 100 mm motor fader with its printed dB scale. Dragging reports touch, travel and release,
/// as a hand on the mock device would. In hardware mode it edits the same draft as the inspector.
struct FaderCell: View {
    let model: AppModel
    @State private var dragging = false
    private let travel: CGFloat = 286
    private let cap: CGFloat = 64
    /// Printed marks and where they sit along the travel, top to bottom.
    private static let marks: [(String, CGFloat)] = [
        ("10", 0), ("5", 0.125), ("0", 0.25), ("−5", 0.375), ("−10", 0.5), ("−20", 0.625), ("−30", 0.75),
        ("−40", 0.8125), ("−50", 0.875), ("−60", 0.9375), ("−∞", 1),
    ]

    var body: some View {
        let position = model.console.faderPosition
        let touched = model.console.faderTouched == true
        ZStack(alignment: .top) {
            scale
            track
            if let position {
                capView(known: true, touched: touched).offset(y: offset(for: position))
            }
            if let target = model.console.faderGhostPosition {
                capView(known: false, touched: false)
                    .offset(y: offset(for: target))
                    .accessibilityElement(children: .ignore)
                    .accessibilityIdentifier("fader.ghost")
                    .accessibilityLabel(
                        model.console.sentFaderTarget == target ? "已发送目标 \(target)" : "召回目标 \(target)")
            }
        }
        .frame(width: 70, height: travel + cap)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { drag in
                    if !dragging {
                        dragging = true
                        model.selection = .fader
                        if model.link == .mock { model.act(.touch(true)) }
                    }
                    let fraction = 1 - (drag.location.y - cap / 2) / travel
                    let value = UInt8(max(0, min(127, (fraction * 127).rounded())))
                    if model.link == .mock {
                        if value != model.console.faderPosition { model.act(.fader(value)) }
                    } else if abs(drag.translation.height) >= 2 {
                        model.recallTarget = Double(value)
                    }
                }
                .onEnded { _ in
                    if model.link == .mock { model.act(.touch(false)) }
                    dragging = false
                }
        )
        .overlay { if model.selection == .fader { selectionStroke(true, radius: 7).padding(.trailing, 13) } }
        .help(model.link == .mock ? "拖动模拟推子" : "拖动编辑召回目标，点击「发送位置」提交")
        .accessibilityIdentifier("fader")
        .accessibilityValue(position.map { String($0) } ?? "—")
        .modifier(ControlMark(model: model, id: "fader"))
    }

    private func offset(for position: UInt8) -> CGFloat { travel * (1 - CGFloat(position) / 127) }

    private var track: some View {
        Capsule().fill(Color(white: 0.055))
            .overlay { Capsule().strokeBorder(Color(white: 0.26), lineWidth: 0.7) }
            .frame(width: 5, height: travel + 31).padding(.top, 16)
    }

    /// Long ticks with numbers on the left of the slot, fine ticks between them on both sides.
    private var scale: some View {
        Canvas { context, size in
            let middle = size.width / 2
            let top = cap / 2
            let ink = GraphicsContext.Shading.color(Color(white: 0.57))
            let unity = top + travel * 0.25
            for offset: CGFloat in [-31, 5] {
                context.stroke(
                    Path(
                        roundedRect: CGRect(x: middle - 19, y: unity + offset, width: 38, height: 26), cornerRadius: 3),
                    with: .color(Color(white: 0.45)), lineWidth: 0.8)
            }
            for (index, mark) in Self.marks.enumerated() {
                let y = top + travel * mark.1
                for side: CGFloat in [-1, 1] {
                    context.fill(
                        Path(CGRect(x: middle + side * 7 - (side < 0 ? 13 : 0), y: y - 0.5, width: 13, height: 1)),
                        with: ink)
                }
                context.draw(
                    Text(mark.0).font(.system(size: 6.5, weight: .medium)).foregroundColor(Color(white: 0.66)),
                    at: CGPoint(x: middle - 20, y: y), anchor: .trailing)
                guard index + 1 < Self.marks.count else { continue }
                let next = top + travel * Self.marks[index + 1].1
                for step in 1..<5 {
                    let minor = y + (next - y) * CGFloat(step) / 5
                    for side: CGFloat in [-1, 1] {
                        context.fill(
                            Path(
                                CGRect(
                                    x: middle + side * 10 - (side < 0 ? 10 : 0), y: minor - 0.3, width: 10,
                                    height: 0.6)), with: .color(Color(white: 0.45)))
                    }
                }
            }
        }
        .frame(width: 70, height: travel + cap)
    }

    /// A metallic cap for the reported position and a dashed outline for the recall target.
    private func capView(known: Bool, touched: Bool) -> some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(
                known
                    ? AnyShapeStyle(
                        LinearGradient(
                            stops: [
                                .init(color: Color(white: 0.95), location: 0),
                                .init(color: Color(white: 0.6), location: 0.3),
                                .init(color: Color(white: 0.92), location: 0.5),
                                .init(color: Color(white: 0.5), location: 0.75),
                                .init(color: Color(white: 0.8), location: 1),
                            ], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(Color.clear)
            )
            .overlay { Rectangle().fill(Color.black.opacity(known ? 0.55 : 0)).frame(height: 1.5) }
            .overlay {
                RoundedRectangle(cornerRadius: 4)
                    .stroke(
                        touched ? Theme.touch : Color(white: known ? 0.25 : 0.7),
                        style: StrokeStyle(lineWidth: touched ? 2.5 : 1, dash: known ? [] : [4, 3]))
            }
            .shadow(color: .black.opacity(known ? 0.6 : 0), radius: 3, y: 2)
            .frame(width: 37, height: cap)
    }
}

private struct ControlMark: ViewModifier {
    let model: AppModel
    let id: String

    func body(content: Content) -> some View {
        content.overlay(alignment: .topLeading) {
            if let tag = model.controlLabel(id)?.color {
                Circle().fill(tag.color).frame(width: 6, height: 6).padding(3).allowsHitTesting(false)
            }
        }
        .opacity(model.panelOpacity(for: id))
    }
}
#endif
