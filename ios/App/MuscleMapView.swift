import SwiftUI
import TrainingCore

private struct MuscleArtwork: Decodable {
    struct Command: Decodable { let op: String; let points: [Double] }
    struct Region: Decodable { let id: String; let commands: [Command]; let x: Double; let y: Double; let mirror: Bool; let show: Bool }
    let outline: [Command]
    let outlineFemale: [Command]
    let front: [Region]
    let back: [Region]

    static let bundled: MuscleArtwork? = {
        guard let url = Bundle.main.url(forResource: "MuscleMap", withExtension: "json"), let bytes = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Self.self, from: bytes)
    }()

    static func path(_ commands: [Command]) -> Path {
        var path = Path()
        for command in commands {
            let p = command.points
            func point(_ offset: Int) -> CGPoint { CGPoint(x: p[offset], y: p[offset + 1]) }
            switch (command.op, p.count) {
            case ("M", 2): path.move(to: point(0))
            case ("L", 2): path.addLine(to: point(0))
            case ("Q", 4): path.addQuadCurve(to: point(2), control: point(0))
            case ("C", 6): path.addCurve(to: point(4), control1: point(0), control2: point(2))
            case ("Z", 0): path.closeSubpath()
            default: break
            }
        }
        return path
    }
}

/// One region of the figure, optionally drawn on both sides of the body.
private struct MuscleShape: Shape {
    let commands: [MuscleArtwork.Command]
    var mirrored = false

    func path(in rect: CGRect) -> Path {
        let scale = min(rect.width / 140, rect.height / 236)
        let shape = MuscleArtwork.path(commands)
        var path = shape
        if mirrored { path.addPath(shape, transform: CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: 140, ty: 0)) }
        return path.applying(CGAffineTransform(scaleX: scale, y: scale))
    }
}

/// What the colours mean on the weekly body map.
struct CoverageLegend: View {
    let language: TrainingLanguage

    var body: some View {
        HStack(spacing: 12) {
            item(.mint, language.text("Target reached", "Նպատակն իրագործված է"))
            item(.orange, language.text("Partial", "Մասնակի"))
            item(.secondary.opacity(0.2), language.text("Untargeted", "Չմարզված"))
        }.font(.caption2)
    }

    private func item(_ color: Color, _ title: String) -> some View {
        HStack(spacing: 4) { Circle().fill(color).frame(width: 8, height: 8); Text(title) }
    }
}

extension EnvironmentValues {
    /// The outline that every body map uses.
    @Entry var bodyFigure = TrainingPreferences.Figure.male
}

/// The front and back of the body with trained muscles coloured. With `select`, muscles react to taps.
struct MuscleFigures: View {
    let values: [String: Double]
    let target: Double
    let language: TrainingLanguage
    var isLabelled = true
    var selected: Set<String> = []
    var select: ((String) -> Void)? = nil
    @Environment(\.bodyFigure) private var bodyFigure

    var body: some View {
        if let artwork = MuscleArtwork.bundled {
            HStack(spacing: isLabelled ? 16 : 6) {
                figure(artwork, back: false)
                figure(artwork, back: true)
            }
        }
    }

    private func figure(_ artwork: MuscleArtwork, back: Bool) -> some View {
        let regions = back ? artwork.back : artwork.front
        let side = back ? language.text("Back", "Հետևից") : language.text("Front", "Առջևից")
        return VStack(spacing: 4) {
            ZStack {
                let outline = bodyFigure == .female ? artwork.outlineFemale : artwork.outline
                MuscleShape(commands: outline).fill(.secondary.opacity(0.14))
                MuscleShape(commands: outline).stroke(.secondary.opacity(0.4), lineWidth: 0.8)
                ForEach(Array(regions.enumerated()), id: \.offset) { _, region in
                    let value = values[region.id, default: 0], shape = MuscleShape(commands: region.commands, mirrored: region.mirror)
                    shape.fill(value >= target ? Color.mint : value > 0 ? .orange : .secondary.opacity(0.22))
                        .opacity(selected.isEmpty || selected.contains(region.id) ? 1 : 0.35)
                    if selected.contains(region.id) { shape.stroke(Color.primary, lineWidth: 1.5) }
                }
            }
            .motion(Motion.reveal, value: values)
            .aspectRatio(140 / 236.0, contentMode: .fit)
            .overlay {
                if let select {
                    GeometryReader { proxy in
                        Color.clear.contentShape(Rectangle()).onTapGesture { point in
                            if let muscle = Self.muscle(at: point, in: proxy.size, regions) { select(muscle) }
                        }
                    }
                }
            }
            // The names next to an interactive map offer the same choices to VoiceOver.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(language.text("Body map", "Մարմնի քարտեզ") + ", " + side)
            // Only the body to tap has a name for UI tests, which would also find the small ones.
            .accessibilityIdentifier(select == nil ? "" : back ? "body-back" : "body-front")
            .accessibilityHidden(select == nil)
            .accessibilityActions {
                if let select {
                    ForEach(MuscleNames.order.filter { muscle in regions.contains { $0.id == muscle } }, id: \.self) { muscle in
                        Button(MuscleNames.name(muscle, language)) { select(muscle) }
                    }
                }
            }
            if isLabelled { Text(side).font(.caption).foregroundStyle(Color.secondaryText) }
        }
    }

    /// The muscle under the finger, or the nearest one within a small distance because some are narrow.
    private static func muscle(at point: CGPoint, in size: CGSize, _ regions: [MuscleArtwork.Region]) -> String? {
        let paths = regions.map { (id: $0.id, path: MuscleShape(commands: $0.commands, mirrored: $0.mirror).path(in: CGRect(origin: .zero, size: size))) }
        if let hit = paths.last(where: { $0.path.contains(point) }) { return hit.id }
        for reach in [6.0, 12, 20] {
            if let near = paths.last(where: { $0.path.strokedPath(StrokeStyle(lineWidth: reach * 2)).contains(point) }) { return near.id }
        }
        return nil
    }
}
