import SwiftUI

/// The formation on the pitch, forwards at the top and the goalkeeper at the bottom, like the site.
struct PitchView: View {
    let challenge: Challenge

    var body: some View {
        VStack(spacing: 0) {
            ForEach(challenge.lines.indices.reversed(), id: \.self) { row in
                let line = challenge.lines[row]
                HStack(spacing: 0) {
                    ForEach(line.players) { player in
                        PlayerView(player: player, role: line.role, shirt: challenge.shirt)
                            .frame(maxWidth: .infinity)
                    }
                }
                .frame(maxHeight: .infinity)
            }
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 4)
        .aspectRatio(0.68, contentMode: .fit)
        .background {
            VStack(spacing: 0) {
                ForEach(0..<10) { band in
                    Color(hex: band.isMultiple(of: 2) ? "#28664f" : "#245e49")
                }
            }
            .overlay {
                PitchLines()
                    .stroke(.white.opacity(0.35), lineWidth: 1)
                    .padding(14)
            }
        }
        .clipShape(.rect(cornerRadius: 8))
    }
}

private struct PitchLines: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path(rect)
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        path.addEllipse(in: CGRect(x: rect.midX - 46, y: rect.midY - 46, width: 92, height: 92))
        let box = CGSize(width: rect.width * 0.48, height: rect.height * 0.14)
        path.addRect(CGRect(origin: CGPoint(x: rect.midX - box.width / 2, y: rect.minY), size: box))
        path.addRect(CGRect(origin: CGPoint(x: rect.midX - box.width / 2, y: rect.maxY - box.height), size: box))
        return path
    }
}

/// One shirt on the pitch with its caption; the jersey number stands in for the hidden name.
struct PlayerView: View {
    let player: Challenge.Player
    let role: String
    let shirt: Challenge.Shirt?

    var body: some View {
        VStack(spacing: 4) {
            ShirtView(jersey: player.jersey, shirt: shirt, goalkeeper: role == "portiere")
                .overlay(alignment: .trailing) {
                    if player.goals > 0 {
                        Text("⚽")
                            .font(.system(size: 12))
                            .alignmentGuide(.trailing) { $0[.leading] + 8 }
                    }
                }
            Text("· · ·")
                .font(.subheadline)
        }
        .foregroundStyle(.white)
        .padding(.vertical, 4)
        .padding(.horizontal, 2)
        .frame(minHeight: 78)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(player.goals > 0 ? "Maglia \(player.jersey), \(role), Marcatore" : "Maglia \(player.jersey), \(role)")
    }
}

/// The shirt drawn like the site's `.shirt`: the palette and pattern of `shirt`, a plain goalkeeper, or the neutral shirt.
struct ShirtView: View {
    let jersey: String
    let shirt: Challenge.Shirt?
    let goalkeeper: Bool

    private var palette: Challenge.Shirt? { goalkeeper ? nil : shirt }
    private var outlined: Bool { ["stripes", "halves", "cross", "bands"].contains(palette?.pattern) }

    var body: some View {
        number
            .font(.system(size: 17, weight: .heavy))
            .padding(.top, 8)
            .frame(width: 52, height: 48)
            .background { fill }
            .clipShape(ShirtShape())
    }

    @ViewBuilder private var number: some View {
        if goalkeeper {
            Text(jersey).foregroundStyle(Color(hex: "#152235"))
        } else if outlined {
            // The site's 2px text stroke, so the number reads on any pattern.
            let stroke = Color(hex: "#121212")
            Text(jersey)
                .foregroundStyle(palette?.textColor.map(Color.init(hex:)) ?? .white)
                .shadow(color: stroke, radius: 0, x: 1)
                .shadow(color: stroke, radius: 0, x: -1)
                .shadow(color: stroke, radius: 0, y: 1)
                .shadow(color: stroke, radius: 0, y: -1)
        } else {
            Text(jersey)
                .foregroundStyle(palette?.textColor.map(Color.init(hex:)) ?? .white)
                .shadow(color: .black, radius: 1, y: 1)
                .shadow(color: .white, radius: 1)
        }
    }

    private var fill: some View {
        Canvas { context, size in
            func paint(_ hex: String, _ x: Double, _ y: Double, _ width: Double, _ height: Double) {
                let rect = CGRect(x: x * size.width, y: y * size.height, width: width * size.width, height: height * size.height)
                context.fill(Path(rect), with: .color(Color(hex: hex)))
            }
            if goalkeeper { return paint("#d4a83a", 0, 0, 1, 1) }
            guard let palette else { return paint("#536176", 0, 0, 1, 1) }
            paint(palette.color, 0, 0, 1, 1)
            // Like the site, a pattern needs the accent colour (and bands their two colours) or the shirt stays plain.
            guard let accent = palette.accentColor else { return }
            switch palette.pattern {
            case "stripes":
                for x in stride(from: 0.0, to: 1, by: 20 / 52) { paint(accent, x, 0, 10 / 52, 1) }
            case "halves":
                paint(accent, 0.5, 0, 0.5, 1)
            case "trim", "sleeves":
                let width = palette.pattern == "sleeves" ? 0.25 : 0.14
                paint(accent, 0, 0, width, 1)
                paint(accent, 1 - width, 0, width, 1)
            case "cross":
                paint(accent, 0.42, 0, 0.16, 1)
                paint(accent, 0, 0.35, 1, 0.16)
            case "bands":
                guard let bands = palette.bandColors, bands.count >= 2 else { return }
                paint(accent, 0, 0.24, 1, 0.07)
                paint(bands[0], 0, 0.31, 1, 0.07)
                paint(bands[1], 0, 0.38, 1, 0.07)
                paint(accent, 0, 0.45, 1, 0.07)
            default:
                break
            }
        }
    }
}

/// The site's shirt `clip-path`.
struct ShirtShape: Shape {
    func path(in rect: CGRect) -> Path {
        let points: [(Double, Double)] = [
            (0.24, 0), (0.36, 0), (0.42, 0.09), (0.58, 0.09), (0.64, 0), (0.76, 0), (1, 0.2),
            (0.85, 0.42), (0.75, 0.34), (0.75, 1), (0.25, 1), (0.25, 0.34), (0.15, 0.42), (0, 0.2),
        ]
        var path = Path()
        path.addLines(points.map { CGPoint(x: rect.minX + $0.0 * rect.width, y: rect.minY + $0.1 * rect.height) })
        path.closeSubpath()
        return path
    }
}
