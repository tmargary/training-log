import SwiftUI
import TrainingCore

private struct MuscleArtwork: Decodable {
    struct Command: Decodable { let op: String; let points: [Double] }
    struct Region: Decodable { let id: String; let commands: [Command]; let x: Double; let y: Double; let mirror: Bool; let show: Bool }
    let outline: [Command]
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

struct MuscleMapView: View {
    let values: [String: Double]
    let target: Double
    let language: TrainingLanguage
    var counts = true

    var body: some View {
        VStack(spacing: 10) {
            if let artwork = MuscleArtwork.bundled {
                HStack(spacing: 16) {
                    figure(artwork, back: false)
                    figure(artwork, back: true)
                }.accessibilityHidden(true)
            }
            HStack(spacing: 12) {
                legend(.mint, counts ? language.text("Target reached", "Նպատակն իրագործված է") : language.text("Primary", "Հիմնական"))
                legend(.orange, counts ? language.text("Partial", "Մասնակի") : language.text("Assisting", "Օժանդակ"))
                legend(.secondary.opacity(0.2), language.text("Untargeted", "Չմարզված"))
            }.font(.caption2)
            if !counts {
                ForEach(MuscleNames.entries.filter { (values[$0.0] ?? 0) > 0 }, id: \.0) { row in
                    HStack {
                        Text(language.text(row.1, row.2))
                        Spacer()
                        Text((values[row.0] ?? 0) >= target ? language.text("Primary", "Հիմնական") : language.text("Assisting", "Օժանդակ"))
                            .foregroundStyle(.secondary)
                    }.font(.caption)
                }
            }
        }
    }

    private func legend(_ color: Color, _ title: String) -> some View {
        HStack(spacing: 4) { Circle().fill(color).frame(width: 8, height: 8); Text(title) }
    }

    private func figure(_ artwork: MuscleArtwork, back: Bool) -> some View {
        VStack(spacing: 4) {
            ZStack {
                MuscleShape(commands: artwork.outline).fill(.secondary.opacity(0.14))
                MuscleShape(commands: artwork.outline).stroke(.secondary.opacity(0.4), lineWidth: 0.8)
                ForEach(Array((back ? artwork.back : artwork.front).enumerated()), id: \.offset) { _, region in
                    let value = values[region.id, default: 0]
                    MuscleShape(commands: region.commands, mirrored: region.mirror)
                        .fill(value >= target ? Color.mint : value > 0 ? .orange : .secondary.opacity(0.22))
                }
            }
            .motion(Motion.reveal, value: values)
            .aspectRatio(140 / 236.0, contentMode: .fit)
            Text(back ? language.text("Back", "Հետևից") : language.text("Front", "Առջևից")).font(.caption).foregroundStyle(.secondary)
        }
    }
}
