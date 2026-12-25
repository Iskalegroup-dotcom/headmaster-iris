import AppKit
import SwiftUI

// ---------------------------------------------------------------------------
// MascotScene — the animated picture at the top of every setup step.
//
// The Headmaster mascot plays each step: it drops in on a parachute while the
// brain downloads, wakes up while the model warms, collects its keys for the
// permissions, chases the pointer for the practice run and celebrates at the
// end. Drawn live; Reduce Motion shows the same scene standing still.
// ---------------------------------------------------------------------------

struct MascotScene: View {
    enum Act: Equatable {
        case hello
        case parachute
        case wake
        case keys
        case chase
        case party
    }

    var act: Act
    /// 0...1 while the step has real progress to show (the download: the
    /// overall fraction, 1 when everything is installed). `nil` when nothing
    /// is under way: the scene then idles and claims no progress.
    var progress: Double? = nil
    /// The step's work is done (model ready, access granted, ...).
    var done = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// How tall every scene is, in points.
    static let height = 168

    static let mascot: Image = {
        if let url = Bundle.module.url(forResource: "app_icon_mark", withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            return Image(nsImage: image)
        }
        return Image(systemName: "sparkles")
    }()

    private let violet = Color(red: 0.55, green: 0.40, blue: 0.98)
    private let pink = Color(red: 0.98, green: 0.45, blue: 0.78)
    private let cyan = Color(red: 0.35, green: 0.85, blue: 1.0)

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion)) { timeline in
            let t = reduceMotion ? 1.3 : timeline.date.timeIntervalSinceReferenceDate
            GeometryReader { proxy in
                let size = proxy.size
                ZStack {
                    backdrop(t, size)
                    stars(t, size)
                    switch act {
                    case .hello: hello(t, size)
                    case .parachute: parachute(t, size)
                    case .wake: wake(t, size)
                    case .keys: keys(t, size)
                    case .chase: chase(t, size)
                    case .party: party(t, size)
                    }
                }
                .frame(width: size.width, height: size.height)
            }
        }
        .frame(height: CGFloat(Self.height))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08))
        )
        .accessibilityHidden(true)
    }

    // MARK: Shared pieces

    private func backdrop(_ t: Double, _ size: CGSize) -> some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.09, green: 0.06, blue: 0.20), Color(red: 0.03, green: 0.03, blue: 0.08)],
                startPoint: .top, endPoint: .bottom
            )
            Circle()
                .fill(RadialGradient(colors: [violet.opacity(0.55), .clear], center: .center, startRadius: 0, endRadius: 150))
                .frame(width: 300, height: 300)
                .offset(x: 40 * sin(t * 0.4), y: 30 + 10 * cos(t * 0.5))
            Circle()
                .fill(RadialGradient(colors: [pink.opacity(0.28), .clear], center: .center, startRadius: 0, endRadius: 120))
                .frame(width: 240, height: 240)
                .offset(x: -size.width * 0.3 + 20 * cos(t * 0.3), y: -30)
        }
    }

    private func stars(_ t: Double, _ size: CGSize) -> some View {
        Canvas { context, canvas in
            for index in 0..<34 {
                let seed = Double(index)
                let x = fract(seed * 0.6180339) * canvas.width
                let y = fract(seed * 0.4142135 + 0.13) * canvas.height
                let twinkle = 0.35 + 0.65 * abs(sin(t * (0.6 + fract(seed * 0.37)) + seed))
                let radius = 0.6 + 1.1 * fract(seed * 0.7321)
                context.fill(
                    Path(ellipseIn: CGRect(x: x, y: y, width: radius * 2, height: radius * 2)),
                    with: .color(.white.opacity(0.5 * twinkle))
                )
            }
        }
    }

    private func mascot(_ side: CGFloat) -> some View {
        Self.mascot
            .resizable()
            .interpolation(.high)
            .frame(width: side, height: side)
            .shadow(color: violet.opacity(0.7), radius: 18)
    }

    private func symbol(_ name: String, _ size: CGFloat, _ color: Color) -> some View {
        Image(systemName: name)
            .font(.system(size: size, weight: .semibold))
            .foregroundStyle(color)
            .shadow(color: color.opacity(0.8), radius: 6)
    }

    private func fract(_ value: Double) -> Double { value - value.rounded(.down) }

    // MARK: Acts

    /// It floats in the middle while a pointer and sparks circle it.
    private func hello(_ t: Double, _ size: CGSize) -> some View {
        ZStack {
            ForEach(0..<3, id: \.self) { ring in
                Circle()
                    .strokeBorder(violet.opacity(0.35 - 0.1 * Double(ring)), lineWidth: 1)
                    .frame(width: 120 + CGFloat(ring) * 44, height: 120 + CGFloat(ring) * 44)
                    .scaleEffect(1 + 0.04 * sin(t * 1.4 + Double(ring)))
            }
            ForEach(0..<5, id: \.self) { index in
                let angle = t * 0.9 + Double(index) * (2 * .pi / 5)
                symbol(["sparkle", "cursorarrow", "sparkles", "hand.tap.fill", "wand.and.stars"][index], 15, [cyan, .white, pink, cyan, pink][index])
                    .offset(x: 96 * cos(angle), y: 46 * sin(angle))
                    .opacity(0.55 + 0.45 * sin(angle))
            }
            mascot(104)
                .offset(y: 5 * sin(t * 1.8))
                .rotationEffect(.degrees(3 * sin(t * 0.9)))
        }
    }

    /// It comes down under a canopy while pieces of its brain rise to meet it.
    /// The bar under it is the download itself; with nothing downloading it
    /// is an empty track with a glint passing over it.
    private func parachute(_ t: Double, _ size: CGSize) -> some View {
        let sway = 14 * sin(t * 1.1)
        let track = max(0, size.width - 48)
        let filled = progress.map(Self.barFill)
        return ZStack {
            ForEach(0..<7, id: \.self) { index in
                let seed = Double(index)
                let travel = fract(t * (0.10 + 0.03 * fract(seed * 0.77)) + seed * 0.31)
                symbol(["brain", "cpu", "bolt.fill", "brain.head.profile", "memorychip", "sparkle", "waveform"][index], 13, index % 2 == 0 ? cyan : pink)
                    .offset(
                        x: (fract(seed * 0.618) - 0.5) * size.width * 0.9,
                        y: size.height * 0.6 - travel * size.height * 1.2
                    )
                    .opacity(0.25 + 0.5 * sin(travel * .pi))
            }
            ZStack {
                Canopy()
                    .fill(LinearGradient(colors: [pink, violet], startPoint: .top, endPoint: .bottom))
                    .frame(width: 150, height: 62)
                    .offset(y: -48)
                Cords()
                    .stroke(Color.white.opacity(0.6), lineWidth: 1)
                    .frame(width: 150, height: 54)
                    .offset(y: 4)
                mascot(64)
                    .offset(y: 44)
            }
            .rotationEffect(.degrees(sway * 0.5), anchor: .top)
            .offset(x: sway, y: -14 + 5 * sin(t * 2.2))

            VStack(spacing: 0) {
                Spacer()
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.10)).frame(height: 5)
                    if let filled {
                        Capsule()
                            .fill(LinearGradient(colors: [cyan, violet, pink], startPoint: .leading, endPoint: .trailing))
                            .frame(width: max(8, track * filled), height: 5)
                    } else {
                        let glint = track * Self.idleGlintWidth
                        Capsule()
                            .fill(LinearGradient(colors: [.clear, cyan.opacity(0.7), .clear], startPoint: .leading, endPoint: .trailing))
                            .frame(width: glint, height: 5)
                            .offset(x: (track - glint) * fract(t * 0.25))
                    }
                }
                .frame(width: track)
                .clipShape(Capsule())
                .padding(.bottom, 12)
            }
            // The scene's own size, not the stack's: the backdrop's glows
            // are taller than the scene, and a stack grows to its tallest
            // child, which put the bar below the bottom edge, out of sight.
            .frame(width: size.width, height: size.height)
        }
    }

    /// How much of the track a progress fills: 0...1, whatever is passed in.
    static func barFill(_ progress: Double) -> Double {
        progress.isFinite ? min(max(progress, 0), 1) : 0
    }

    /// The idle glint's share of the track.
    static let idleGlintWidth = 0.22

    /// Rings pulse out of it; it sleeps until the model is ready.
    private func wake(_ t: Double, _ size: CGSize) -> some View {
        ZStack {
            ForEach(0..<4, id: \.self) { ring in
                let phase = fract(t * (done ? 0.5 : 0.28) + Double(ring) * 0.25)
                Circle()
                    .strokeBorder((done ? cyan : violet).opacity(0.7 * (1 - phase)), lineWidth: 2)
                    .frame(width: 70 + phase * 230, height: 70 + phase * 230)
            }
            mascot(100)
                .scaleEffect(1 + (done ? 0.05 : 0.025) * sin(t * (done ? 4 : 1.6)))
                .rotationEffect(.degrees(done ? 4 * sin(t * 3) : -8))
                .saturation(done ? 1 : 0.55)
            if done {
                ForEach(0..<6, id: \.self) { index in
                    let angle = t * 1.6 + Double(index) * (.pi / 3)
                    symbol("bolt.fill", 14, index % 2 == 0 ? cyan : pink)
                        .offset(x: 84 * cos(angle), y: 54 * sin(angle))
                }
            } else {
                ForEach(0..<3, id: \.self) { index in
                    let phase = fract(t * 0.35 + Double(index) * 0.33)
                    Text("z")
                        .font(.system(size: 14 + CGFloat(index) * 5, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white.opacity(0.85 * (1 - phase)))
                        .offset(x: 52 + phase * 34, y: -24 - phase * 46)
                }
            }
        }
    }

    /// The three things it asks for circle it like keys on a ring.
    private func keys(_ t: Double, _ size: CGSize) -> some View {
        ZStack {
            Ellipse()
                .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4, 6]))
                .foregroundStyle(Color.white.opacity(0.25))
                .frame(width: 250, height: 96)
            ForEach(0..<3, id: \.self) { index in
                let angle = t * 0.8 + Double(index) * (2 * .pi / 3)
                let front = sin(angle)
                ZStack {
                    Circle().fill(Color.black.opacity(0.45)).frame(width: 40, height: 40)
                    Circle().strokeBorder([cyan, pink, violet][index].opacity(0.9), lineWidth: 1.5).frame(width: 40, height: 40)
                    symbol(["key.fill", "eye.fill", "mic.fill"][index], 16, [cyan, pink, .white][index])
                }
                .scaleEffect(0.8 + 0.25 * (front + 1) / 2)
                .offset(x: 125 * cos(angle), y: 48 * front)
                .zIndex(front)
            }
            mascot(92)
                .offset(y: 4 * sin(t * 2))
                .zIndex(0.1)
        }
    }

    /// It follows a pointer across the scene; the pointer clicks.
    private func chase(_ t: Double, _ size: CGSize) -> some View {
        let lap = fract(t * 0.22)
        let x = (lap - 0.5) * (size.width * 0.62)
        let y = 26 * sin(lap * 4 * .pi)
        let click = fract(t * 0.88)
        return ZStack {
            Circle()
                .strokeBorder(cyan.opacity(0.9 * (1 - click)), lineWidth: 2)
                .frame(width: 10 + click * 60, height: 10 + click * 60)
                .offset(x: x + 70, y: y)
            symbol("cursorarrow", 26, .white)
                .offset(x: x + 78, y: y + 10)
            mascot(84)
                .offset(x: x - 20, y: y * 0.5 + 4 * sin(t * 6))
                .rotationEffect(.degrees(6 * cos(lap * 4 * .pi)))
        }
    }

    /// Confetti, and it jumps.
    private func party(_ t: Double, _ size: CGSize) -> some View {
        ZStack {
            Canvas { context, canvas in
                for index in 0..<70 {
                    let seed = Double(index)
                    let fall = fract(t * (0.16 + 0.12 * fract(seed * 0.531)) + fract(seed * 0.291))
                    let x = fract(seed * 0.6180339) * canvas.width + 12 * sin(t * 2 + seed)
                    let y = fall * (canvas.height + 20) - 10
                    let colors = [cyan, pink, violet, Color.white, Color.yellow]
                    var piece = context
                    piece.translateBy(x: x, y: y)
                    piece.rotate(by: .radians(t * 3 + seed))
                    piece.fill(Path(CGRect(x: -3, y: -1.5, width: 6, height: 3)), with: .color(colors[index % colors.count].opacity(0.9)))
                }
            }
            mascot(104)
                .offset(y: -14 * abs(sin(t * 3.2)))
                .rotationEffect(.degrees(7 * sin(t * 3.2)))
        }
    }
}

/// The parachute's dome, scalloped along the bottom.
private struct Canopy: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY), control: CGPoint(x: rect.midX, y: rect.minY - rect.height * 0.9))
        let scallops = 4
        let width = rect.width / CGFloat(scallops)
        for index in (0..<scallops).reversed() {
            let end = CGPoint(x: rect.minX + CGFloat(index) * width, y: rect.maxY)
            path.addQuadCurve(to: end, control: CGPoint(x: end.x + width / 2, y: rect.maxY - 12))
        }
        path.closeSubpath()
        return path
    }
}

/// The lines from the canopy's edge down to the mascot.
private struct Cords: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let bottom = CGPoint(x: rect.midX, y: rect.maxY)
        for index in 0...4 {
            path.move(to: CGPoint(x: rect.minX + rect.width * CGFloat(index) / 4, y: rect.minY))
            path.addLine(to: bottom)
        }
        return path
    }
}
