import SwiftUI

/// The formation on the pitch, forwards at the top and the goalkeeper at the bottom, like the site.
struct PitchView: View {
    let state: GameState
    /// A tapped shirt, after it is selected.
    var open: (Challenge.Player) -> Void = { _ in }
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var waveStart = Date.now
    private var challenge: Challenge { state.challenge }
    /// The site's ola: a won lineup keeps waving, also when the challenge is reopened.
    private var waving: Bool { state.finished && state.guessedCount == state.players.count && !reduceMotion }

    /// The site's `ola-wave` at `time` seconds: a 2.4 s loop that is fully up (1) at 10% and back down (0) by 22%.
    static func wave(_ time: Double) -> Double {
        guard time > 0 else { return 0 }
        let progress = time.truncatingRemainder(dividingBy: 2.4) / 2.4
        func ease(_ x: Double) -> Double { x * x * (3 - 2 * x) }
        if progress < 0.10 { return ease(progress / 0.10) }
        if progress < 0.22 { return 1 - ease((progress - 0.10) / 0.12) }
        return 0
    }

    var body: some View {
        TimelineView(.animation(paused: !waving)) { timeline in
            let time = timeline.date.timeIntervalSince(waveStart)
            VStack(spacing: 0) {
                ForEach(challenge.lines.indices.reversed(), id: \.self) { row in
                    let line = challenge.lines[row]
                    HStack(spacing: 0) {
                        ForEach(Array(line.players.enumerated()), id: \.element.id) { column, player in
                            // From goalkeeper to forwards: 110 ms a line and 35 ms a shirt, like the site.
                            let lift = waving ? Self.wave(time - Double(row) * 0.11 - Double(column) * 0.035) : 0
                            Button { state.select(player); open(player) } label: {
                                PlayerView(
                                    player: player, role: line.role, shirt: challenge.shirt,
                                    outcome: state.visibleOutcome(of: player) == nil ? nil : player.name,
                                    guessed: state.visibleOutcome(of: player) == .guessed,
                                    attempts: state.attempts(of: player).count,
                                    selected: state.selected == player.id && !state.finished,
                                    celebrations: state.celebrations[player.id] ?? 0)
                                .background(.white.opacity(0.14 * lift), in: .rect(cornerRadius: 6))
                                .offset(y: -8 * lift)
                            }
                            .buttonStyle(.plain)
                            .allowsHitTesting(!state.finished)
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
        .onChange(of: waving) { if waving { waveStart = .now } }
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
    /// The original name, once the shirt is guessed or revealed.
    var outcome: String?
    var guessed = false
    var attempts = 0
    var selected = false
    var celebrations = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var details: String? {
        var parts: [String] = []
        if player.goals > 0 { parts.append("Marcatore") }
        if outcome != nil { parts.append(attempts == 1 ? "1 tentativo" : "\(attempts) tentativi") }
        return parts.isEmpty ? nil : parts.joined(separator: ", ")
    }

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
            // The blanks hold the height of both lines: a shrunk name or a shirt still to guess leaves the card the same size.
            ZStack {
                Text(" ")
                Text(outcome ?? "· · ·")
                    .fontWeight(outcome == nil ? .regular : .bold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.1)
            }
            .font(.subheadline)
            Text(outcome == nil ? " " : "\(attempts)").font(.caption).monospacedDigit().foregroundStyle(.white.opacity(0.8))
        }
        .foregroundStyle(.white)
        .padding(.vertical, 4)
        .padding(.horizontal, 2)
        .frame(maxWidth: 68)
        .background(selected ? Color(hex: "#10233c").opacity(0.33) : .clear, in: .rect(cornerRadius: 6))
        .overlay { RoundedRectangle(cornerRadius: 6).stroke(selected ? Color(hex: "#c9e1ff") : .clear, lineWidth: 2) }
        // The site's 200 ms accent: the guessed shirt hops 3 pt.
        .keyframeAnimator(initialValue: 0.0, trigger: reduceMotion ? 0 : celebrations) { view, lift in
            view.offset(y: lift)
        } keyframes: { _ in
            KeyframeTrack {
                LinearKeyframe(0, duration: 0.001)
                CubicKeyframe(-3, duration: 0.09)
                CubicKeyframe(0, duration: 0.11)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(outcome.map { "Maglia \(player.jersey), \($0), \(guessed ? "Indovinato" : "Rivelato")" } ?? "Maglia \(player.jersey), \(role)")
        .accessibilityValue(details ?? "")
        .accessibilityAddTraits(selected ? .isSelected : [])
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
            let rect = CGRect(origin: .zero, size: size)
            if goalkeeper { context.fill(Path(rect), with: .color(Color(hex: "#d4a83a"))) } else { context.paint(palette, in: rect) }
        }
    }
}

extension GraphicsContext {
    /// The colours and pattern of a club's shirt over `rect`; without a palette, the neutral shirt.
    func paint(_ shirt: Challenge.Shirt?, in rect: CGRect) {
        func paint(_ hex: String, _ x: Double, _ y: Double, _ width: Double, _ height: Double) {
            let part = CGRect(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height, width: width * rect.width, height: height * rect.height)
            fill(Path(part), with: .color(Color(hex: hex)))
        }
        guard let shirt else { return paint("#536176", 0, 0, 1, 1) }
        paint(shirt.color, 0, 0, 1, 1)
        // Like the site, a pattern needs the accent colour (and bands their two colours) or the shirt stays plain.
        guard let accent = shirt.accentColor else { return }
        switch shirt.pattern {
        case "stripes":
            for x in stride(from: 0.0, to: 1, by: 20 / 52) { paint(accent, x, 0, 10 / 52, 1) }
        case "halves":
            paint(accent, 0.5, 0, 0.5, 1)
        case "trim", "sleeves":
            let width = shirt.pattern == "sleeves" ? 0.25 : 0.14
            paint(accent, 0, 0, width, 1)
            paint(accent, 1 - width, 0, width, 1)
        case "cross":
            paint(accent, 0.42, 0, 0.16, 1)
            paint(accent, 0, 0.35, 1, 0.16)
        case "bands":
            guard let bands = shirt.bandColors, bands.count >= 2 else { return }
            paint(accent, 0, 0.24, 1, 0.07)
            paint(bands[0], 0, 0.31, 1, 0.07)
            paint(bands[1], 0, 0.38, 1, 0.07)
            paint(accent, 0, 0.45, 1, 0.07)
        default:
            break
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
