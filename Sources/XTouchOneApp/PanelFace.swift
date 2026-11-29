#if os(macOS)
import SwiftUI
import XTouchOnePanel

/// The front face uses the proportions of the straight-on hardware photo. The window scales it as one unit.
struct SurfacePanelView: View {
    let model: AppModel
    static let naturalSize = CGSize(width: 516, height: 678)

    var body: some View {
        ZStack(alignment: .topLeading) {
            chassis
            PanelSilkscreen().allowsHitTesting(false)

            place(26, 73, 77, 77) { EncoderCell(model: model) }
            place(35, 159, 59, 44) { LCDView(model: model) }
            place(134, 72, 370, 71) { SegmentDisplayView(model: model) }

            place(188, 165, 316, 43) { keyRow(.channel) }
            place(188, 232, 316, 43) { keyRow(.function) }
            place(134, 299, 370, 43) { keyRow(.transportModes) }
            place(140, 354, 357, 39) {
                HStack(spacing: 13) {
                    ForEach(XTouchOnePanelLayout.keys(in: .transport)) { key in
                        TransportKey(model: model, key: key, symbol: Self.transportSymbols[key.label] ?? "circle.fill")
                    }
                }
            }

            place(30, 265, 70, 350) { FaderCell(model: model) }
            place(87, 299, 32, 147) { MeterView(model: model) }
            place(137, 401, 133, 94) { BankView(model: model) }
            place(134, 499, 138, 137) { NavigationCluster(model: model) }
            place(279, 435, 198, 198) { JogCell(model: model) }
            if let scrub = XTouchOnePanelLayout.keys(in: .scrub).first {
                place(456, 412, 48, 43) { KeyCell(model: model, key: scrub) }
            }
        }
        .frame(width: Self.naturalSize.width, height: Self.naturalSize.height)
    }

    private var chassis: some View {
        let shell = UnevenRoundedRectangle(
            topLeadingRadius: 13, bottomLeadingRadius: 37, bottomTrailingRadius: 37, topTrailingRadius: 13)
        return
            shell
            .fill(
                LinearGradient(
                    stops: [
                        .init(color: Color(white: 0.12), location: 0),
                        .init(color: Color(white: 0.31), location: 0.024),
                        .init(color: Color(white: 0.19), location: 0.074),
                        .init(color: Color(white: 0.21), location: 0.94),
                        .init(color: Color(white: 0.09), location: 1),
                    ], startPoint: .top, endPoint: .bottom)
            )
            .overlay {
                shell.strokeBorder(
                    LinearGradient(
                        colors: [Color(white: 0.48), Color(white: 0.12)], startPoint: .topLeading,
                        endPoint: .bottomTrailing),
                    lineWidth: 2)
            }
            .shadow(color: .black.opacity(0.55), radius: 11, y: 5)
            .allowsHitTesting(false)
    }

    private func keyRow(_ group: XTouchOnePanelGroup) -> some View {
        HStack(spacing: 6) {
            ForEach(XTouchOnePanelLayout.keys(in: group)) { KeyCell(model: model, key: $0) }
        }
    }

    private func place<Content: View>(
        _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, @ViewBuilder content: () -> Content
    ) -> some View {
        content().frame(width: width, height: height).position(x: x + width / 2, y: y + height / 2)
    }

    private static let transportSymbols = [
        "REW": "backward.fill", "FWD": "forward.fill", "STOP": "stop.fill",
        "PLAY": "play.fill", "RECORD": "circle.fill",
    ]
}

/// Recesses, screw heads and printed legends are part of the chassis under the live controls.
private struct PanelSilkscreen: View {
    var body: some View {
        Canvas { context, _ in
            let recesses = [
                CGRect(x: 18, y: 55, width: 111, height: 156),
                CGRect(x: 118, y: 148, width: 65, height: 63),
                CGRect(x: 188, y: 149, width: 48, height: 62),
                CGRect(x: 244, y: 149, width: 260, height: 62),
                CGRect(x: 188, y: 215, width: 316, height: 62),
                CGRect(x: 134, y: 282, width: 370, height: 114),
            ]
            for rect in recesses {
                context.fill(Path(roundedRect: rect, cornerRadius: 6), with: .color(Color(white: 0.15)))
            }
            let faderWell = Path { path in
                path.move(to: CGPoint(x: 25, y: 215))
                path.addLine(to: CGPoint(x: 176, y: 215))
                path.addQuadCurve(to: CGPoint(x: 183, y: 222), control: CGPoint(x: 183, y: 215))
                path.addLine(to: CGPoint(x: 183, y: 271))
                path.addQuadCurve(to: CGPoint(x: 176, y: 278), control: CGPoint(x: 183, y: 278))
                path.addLine(to: CGPoint(x: 138, y: 278))
                path.addQuadCurve(to: CGPoint(x: 130, y: 286), control: CGPoint(x: 130, y: 278))
                path.addLine(to: CGPoint(x: 130, y: 624))
                path.addQuadCurve(to: CGPoint(x: 123, y: 631), control: CGPoint(x: 130, y: 631))
                path.addLine(to: CGPoint(x: 25, y: 631))
                path.addQuadCurve(to: CGPoint(x: 18, y: 624), control: CGPoint(x: 18, y: 631))
                path.addLine(to: CGPoint(x: 18, y: 222))
                path.addQuadCurve(to: CGPoint(x: 25, y: 215), control: CGPoint(x: 18, y: 215))
                path.closeSubpath()
            }
            context.fill(faderWell, with: .color(Color(white: 0.15)))
            context.stroke(
                Path(roundedRect: CGRect(x: 137, y: 401, width: 133, height: 94), cornerRadius: 6),
                with: .color(Color(white: 0.14)), lineWidth: 1.5)

            let screws: [CGPoint] = [
                CGPoint(x: 28, y: 65), CGPoint(x: 493, y: 54), CGPoint(x: 28, y: 237), CGPoint(x: 64, y: 268),
                CGPoint(x: 292, y: 219), CGPoint(x: 453, y: 219), CGPoint(x: 146, y: 411), CGPoint(x: 378, y: 411),
                CGPoint(x: 66, y: 612), CGPoint(x: 146, y: 612), CGPoint(x: 276, y: 612), CGPoint(x: 479, y: 612),
            ]
            for point in screws {
                let head = Path(ellipseIn: CGRect(x: point.x - 6, y: point.y - 6, width: 12, height: 12))
                context.fill(head, with: .color(Color(white: 0.19)))
                context.stroke(head, with: .color(Color(white: 0.12)), lineWidth: 0.8)
                let cross = Path { path in
                    path.move(to: CGPoint(x: point.x - 2.6, y: point.y))
                    path.addLine(to: CGPoint(x: point.x + 2.6, y: point.y))
                    path.move(to: CGPoint(x: point.x, y: point.y - 2.6))
                    path.addLine(to: CGPoint(x: point.x, y: point.y + 2.6))
                }
                context.stroke(cross, with: .color(Color(white: 0.08)), lineWidth: 1.2)
            }

            let ink = Color(white: 0.67)
            let brand =
                Text("X").font(.system(size: 34, weight: .bold, design: .serif)).italic()
                + Text("TOUCH ONE").font(.system(size: 13, weight: .semibold)).tracking(1.5)
            context.draw(brand.foregroundColor(ink), at: CGPoint(x: 33, y: 243), anchor: .leading)
            let title = Text("UNIVERSAL CONTROL SURFACE")
                .font(.system(size: 14, weight: .semibold).width(.expanded))
                .tracking(2.3)
                .foregroundColor(ink)
            context.draw(title, at: CGPoint(x: 137, y: 61), anchor: .leading)
            for (label, x, y) in [("CHANNEL", 399.5, 156.0), ("FUNCTION", 346, 223), ("TRANSPORT", 319, 290)] {
                context.draw(
                    Text(label).font(.system(size: 10, weight: .bold)).tracking(0.65).foregroundColor(ink),
                    at: CGPoint(x: x, y: y))
            }
            let brandMark = Path { path in
                path.move(to: CGPoint(x: 121, y: 183))
                path.addLine(to: CGPoint(x: 135, y: 162))
                path.addQuadCurve(to: CGPoint(x: 143, y: 162), control: CGPoint(x: 139, y: 158))
                path.addLine(to: CGPoint(x: 156, y: 182))
                path.addQuadCurve(to: CGPoint(x: 153, y: 187), control: CGPoint(x: 159, y: 187))
                path.addLine(to: CGPoint(x: 122, y: 187))
                path.addQuadCurve(to: CGPoint(x: 121, y: 183), control: CGPoint(x: 118, y: 187))
                path.closeSubpath()
                path.move(to: CGPoint(x: 130, y: 182))
                path.addLine(to: CGPoint(x: 137, y: 170))
                path.addQuadCurve(to: CGPoint(x: 130, y: 182), control: CGPoint(x: 150, y: 173))
            }
            context.stroke(
                brandMark, with: .color(ink.opacity(0.8)), style: StrokeStyle(lineWidth: 1, lineJoin: .round))
            context.draw(Text("behringer").font(.system(size: 10)).foregroundColor(ink), at: CGPoint(x: 139, y: 195))
        }
        .accessibilityHidden(true)
    }
}
#endif
