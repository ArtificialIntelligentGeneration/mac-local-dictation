import SwiftUI

// MARK: - Стиль и геометрия

private enum Style {
    static let ink = Color(red: 7 / 255, green: 8 / 255, blue: 11 / 255)
    static let halo = Color(red: 178 / 255, green: 209 / 255, blue: 242 / 255)
    static let glassRim = Color(red: 173 / 255, green: 204 / 255, blue: 240 / 255)
    static let glassFill = Color(red: 140 / 255, green: 168 / 255, blue: 209 / 255)
    static let sheen = Color(red: 235 / 255, green: 245 / 255, blue: 255 / 255)
    static let gloss = Color(red: 223 / 255, green: 231 / 255, blue: 242 / 255)
    static let eyeWhite = Color(red: 242 / 255, green: 246 / 255, blue: 255 / 255)
    static let eyeRed = Color(red: 255 / 255, green: 66 / 255, blue: 54 / 255)
    static let holo = Color(red: 150 / 255, green: 190 / 255, blue: 230 / 255)
    static let core = Color(red: 238 / 255, green: 242 / 255, blue: 248 / 255)

    static let armPivot = CGPoint(x: 24, y: 60)
    static let armPieces: Set<String> = ["arm", "paw", "claws"]
    static let swordPieces: Set<String> = ["sword", "fuller", "edge", "hilt"]
    static let swordPivot = CGPoint(x: 70, y: 48)

    static let panelW: CGFloat = 120
    static let panelH: CGFloat = 138
    static let pad: CGFloat = 14
}

private func artScale(for size: CGSize) -> (s: CGFloat, offset: CGPoint) {
    let s = min(
        (size.width - Style.pad * 2) / KnightArt.viewW,
        (size.height - Style.pad * 2) / KnightArt.viewH
    )
    return (
        s,
        CGPoint(
            x: (size.width - KnightArt.viewW * s) / 2,
            y: (size.height - KnightArt.viewH * s) / 2
        )
    )
}

private func applyArtTransform(_ context: inout GraphicsContext, size: CGSize) {
    let (s, offset) = artScale(for: size)
    context.translateBy(x: offset.x, y: offset.y)
    context.scaleBy(x: s, y: s)
}

private func voiceAmp(_ t: Double) -> Double {
    let a = sin(t * 6.9) * sin(t * 2.3)
    let b = sin(t * 11.7 + 1.3) * 0.35
    return min(1, max(0, 0.45 + 0.45 * a + b * 0.3))
}

// MARK: - Физика захвата

enum GrabPart {
    case sword, cape, body
}

/// Демпфированный маятник: тело висит на точке захвата, драйвится скоростью
/// мыши и сопротивляется рывками. Интегрируется на каждом кадре.
@MainActor
final class KnightMotion {
    private(set) var angle: Double = 0
    private var omega: Double = 0
    private var lastUpdate: TimeInterval = 0
    private var lastKick: TimeInterval = 0

    /// Скорость мыши (экранные точки/с), обновляется контроллером панели.
    var dragVelocityX: Double = 0
    var dragVelocityY: Double = 0

    func step(now: TimeInterval, grabbed: GrabPart?) -> Double {
        if lastUpdate == 0 || now - lastUpdate > 0.5 {
            lastUpdate = now
        }
        let dt = min(max(now - lastUpdate, 0), 1.0 / 30.0)
        lastUpdate = now
        guard dt > 0 else {
            return angle
        }

        // Параметры подвеса: равновесие, жёсткость, демпфирование, связь с мышью
        let eq: Double
        let freq: Double
        let damp: Double
        let drive: Double
        let maxA: Double
        switch grabbed {
        case .sword:
            // длинный маятник: висит тяжело, качается медленно
            eq = -24; freq = 3.2; damp = 1.4; drive = 0.055; maxA = 50
        case .cape:
            // тряпка: болтается легко и размашисто
            eq = 16; freq = 4.8; damp = 0.9; drive = 0.085; maxA = 62
        case .body:
            // взят за корпус: жёсткий, лишь слегка кренится против движения
            eq = 0; freq = 9.5; damp = 5.5; drive = 0.030; maxA = 12
        case nil:
            // отпущен: возвращается в вертикаль
            eq = 0; freq = 5.5; damp = 2.0; drive = 0; maxA = 62
        }

        // Уравнение маятника: восстановление к равновесию + демпфер + драйв мыши
        omega += (-(freq * freq) * (angle - eq) - 2 * damp * omega - drive * dragVelocityX) * dt

        // Сопротивление: дёргается против отклонения, когда его несут
        if let grabbed, grabbed != .body, now - lastKick > 0.65 {
            lastKick = now
            omega += angle >= eq ? -85 : 85
        }

        omega = min(max(omega, -400), 400)
        angle += omega * dt
        angle = min(max(angle, -maxA), maxA)

        let decay = exp(-dt * 6)
        dragVelocityX *= decay
        dragVelocityY *= decay
        return angle
    }
}

// MARK: - Главный вид

struct FloatingButtonView: View {
    @ObservedObject var model: DictationController
    let motion: KnightMotion
    let onDragChanged: (CGSize) -> Void
    let onDragEnded: () -> Void

    @State private var isHovering = false
    @State private var isDragging = false
    @State private var grabPart: GrabPart = .body
    @State private var smashStart: Date?

    var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let tick = Int(time / 0.12)
            let smashPhase = currentSmashPhase(now: timeline.date)
            let smashing = smashPhase >= 0 && smashPhase < 1
            let cloaked = model.status == .idle && !isHovering && !isDragging && !smashing
            let amp = model.status == .recording ? voiceAmp(time) : 0
            let angle = motion.step(now: time, grabbed: isDragging ? grabPart : nil)

            ZStack {
                if model.status == .recording {
                    RecordingAuraView(amp: amp)
                }

                SolidKnightView(
                    typing: model.status == .transcribing,
                    tick: tick,
                    smashPhase: smashPhase
                )
                .opacity(cloaked ? 0 : (model.status == .unavailable ? 0.5 : 1))

                GlassKnightView(time: time)
                    .opacity(cloaked ? 1 : 0)

                HoloKeyboardView(tick: tick, smashPhase: smashPhase)
                    .opacity(keyboardOpacity(smashPhase: smashPhase))
                    .offset(y: model.status == .transcribing || smashing ? 0 : 6)

                KnightEffectsView(
                    status: model.status,
                    tick: tick,
                    amp: amp,
                    grabbed: isDragging ? grabPart : nil
                )
            }
            .rotationEffect(.degrees(angle), anchor: rotationAnchor)
            .offset(bodyResistanceOffset)
            .animation(.easeInOut(duration: 0.35), value: cloaked)
            .animation(.easeInOut(duration: 0.25), value: model.status)
        }
        .frame(width: Style.panelW, height: Style.panelH)
        .scaleEffect(isDragging ? 1.05 : (isHovering ? 1.03 : 1))
        .animation(.spring(response: 0.24, dampingFraction: 0.72), value: isHovering)
        .animation(.spring(response: 0.24, dampingFraction: 0.72), value: isDragging)
        .contentShape(Rectangle())
        .onHover { hovering in
            isHovering = hovering
        }
        .onTapGesture {
            model.toggleDictation()
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 4)
                .onChanged { value in
                    if !isDragging {
                        isDragging = true
                        grabPart = hitTest(value.startLocation)
                    }
                    onDragChanged(value.translation)
                }
                .onEnded { _ in
                    isDragging = false
                    onDragEnded()
                }
        )
        .onChange(of: model.status) { oldStatus, newStatus in
            if oldStatus == .transcribing && newStatus != .transcribing {
                smashStart = Date()
            }
        }
        .help(model.status.title)
    }

    private func currentSmashPhase(now: Date) -> Double {
        guard let start = smashStart else {
            return -1
        }
        let p = now.timeIntervalSince(start) / 0.8
        return p > 1 ? -1 : max(0, p)
    }

    private func keyboardOpacity(smashPhase: Double) -> Double {
        if model.status == .transcribing {
            return 1
        }
        if smashPhase >= 0 && smashPhase < 1 {
            return 1 - smashPhase * smashPhase
        }
        return 0
    }

    /// Взят за корпус — упирается: корпус отстаёт от направления движения.
    private var bodyResistanceOffset: CGSize {
        guard isDragging, grabPart == .body else {
            return .zero
        }
        let dx = min(max(-motion.dragVelocityX * 0.004, -6), 6)
        let dy = min(max(motion.dragVelocityY * 0.004, -6), 6)
        return CGSize(width: dx, height: dy)
    }

    /// Точка подвеса совпадает с местом захвата.
    private var rotationAnchor: UnitPoint {
        switch grabPart {
        case .sword:
            return UnitPoint(x: 0.78, y: 0.18)
        case .cape:
            return UnitPoint(x: 0.72, y: 0.45)
        case .body:
            return .center
        }
    }

    private func hitTest(_ point: CGPoint) -> GrabPart {
        let (s, offset) = artScale(for: CGSize(width: Style.panelW, height: Style.panelH))
        let art = CGPoint(x: (point.x - offset.x) / s, y: (point.y - offset.y) / s)

        for piece in KnightArt.pieces where Style.swordPieces.contains(piece.name) {
            if piece.path.contains(art) {
                return .sword
            }
        }
        for piece in KnightArt.pieces where piece.name == "cape" {
            if piece.path.contains(art) {
                return .cape
            }
        }
        return .body
    }
}

// MARK: - Красная аура записи

private struct RecordingAuraView: View {
    let amp: Double

    var body: some View {
        Canvas { context, size in
            var ctx = context
            applyArtTransform(&ctx, size: size)
            let pieces = KnightArt.pieces.filter { $0.glassVisible }
            ctx.opacity = 0.16 + 0.30 * amp
            ctx.drawLayer { layer in
                layer.addFilter(.blur(radius: 7 + 6 * amp))
                for piece in pieces {
                    layer.fill(piece.path, with: .color(Style.eyeRed))
                }
            }
        }
    }
}

// MARK: - Сплошной рыцарь (+ взмах меча с красным следом)

private struct SolidKnightView: View {
    let typing: Bool
    let tick: Int
    let smashPhase: Double

    var body: some View {
        Canvas { context, size in
            var ctx = context
            applyArtTransform(&ctx, size: size)
            let pieces = KnightArt.pieces
            let smashing = smashPhase >= 0 && smashPhase < 1
            let swingAngle = smashing ? swordSwingAngle(smashPhase) : 0
            var trailDrawn = false

            // стикерный светлый кант по силуэту (без внутренних швов)
            var haloCtx = ctx
            haloCtx.opacity = 0.16
            haloCtx.drawLayer { layer in
                for piece in pieces {
                    layer.stroke(
                        piece.path,
                        with: .color(Style.halo),
                        style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round)
                    )
                }
                layer.blendMode = .destinationOut
                for piece in pieces {
                    layer.fill(piece.path, with: .color(.black))
                }
            }

            for piece in pieces {
                var local = ctx

                if typing && Style.armPieces.contains(piece.name) {
                    let angle = Angle.degrees(tick % 2 == 0 ? -14 : -6)
                    local.translateBy(x: Style.armPivot.x, y: Style.armPivot.y)
                    local.rotate(by: angle)
                    local.translateBy(x: -Style.armPivot.x, y: -Style.armPivot.y)
                }

                if smashing && Style.swordPieces.contains(piece.name) {
                    // красный след взмаха — веер призрачных копий клинка позади
                    if !trailDrawn && piece.name == "sword" {
                        trailDrawn = true
                        drawTrail(&ctx, swingAngle: swingAngle, phase: smashPhase)
                    }
                    local.translateBy(x: Style.swordPivot.x, y: Style.swordPivot.y)
                    local.rotate(by: .degrees(swingAngle))
                    local.translateBy(x: -Style.swordPivot.x, y: -Style.swordPivot.y)
                }

                let box = piece.path.boundingRect
                local.fill(
                    piece.path,
                    with: .linearGradient(
                        Gradient(colors: [piece.top, piece.base]),
                        startPoint: CGPoint(x: box.midX, y: box.minY),
                        endPoint: CGPoint(x: box.midX, y: box.maxY)
                    )
                )
                if piece.gloss > 0 {
                    local.fill(piece.path, with: .color(Style.gloss.opacity(piece.gloss * 0.5)))
                }
                local.stroke(
                    piece.path,
                    with: .color(Style.ink),
                    style: StrokeStyle(lineWidth: 1.8, lineJoin: .round)
                )
            }

            ctx.fill(KnightArt.coreSeam(), with: .color(Style.core.opacity(0.9)))
        }
    }

    /// Веер красных призраков клинка позади текущего положения.
    private func drawTrail(_ ctx: inout GraphicsContext, swingAngle: Double, phase: Double) {
        guard phase > 0.18 else {
            return
        }
        let fade = phase < 0.65 ? 1.0 : max(0, 1 - (phase - 0.65) / 0.35)
        guard fade > 0, let swordPath = KnightArt.pieces.first(where: { $0.name == "sword" })?.path else {
            return
        }

        let trail = ctx
        trail.drawLayer { layer in
            layer.addFilter(.blur(radius: 1.6))
            for i in 1...7 {
                let ghostAngle = swingAngle - Double(i) * 9
                if ghostAngle < -30 {
                    continue
                }
                var ghost = layer
                ghost.translateBy(x: Style.swordPivot.x, y: Style.swordPivot.y)
                ghost.rotate(by: .degrees(ghostAngle))
                ghost.translateBy(x: -Style.swordPivot.x, y: -Style.swordPivot.y)
                let alpha = 0.30 * (1 - Double(i) / 8) * fade
                ghost.fill(swordPath, with: .color(Style.eyeRed.opacity(alpha)))
            }
        }
    }

    private func swordSwingAngle(_ p: Double) -> Double {
        if p < 0.18 {
            return -22 * (p / 0.18)
        }
        if p < 0.55 {
            let q = (p - 0.18) / 0.37
            let eased = 1 - pow(1 - q, 3)
            return -22 + 185 * eased
        }
        let q = (p - 0.55) / 0.45
        let eased = q * q * (3 - 2 * q)
        return 163 - 163 * eased
    }
}

// MARK: - Стеклянный рыцарь

private struct GlassKnightView: View {
    let time: Double

    var body: some View {
        Canvas { context, size in
            var ctx = context
            applyArtTransform(&ctx, size: size)
            let pieces = KnightArt.pieces.filter { $0.glassVisible }

            var glow = ctx
            glow.opacity = 0.20
            glow.drawLayer { layer in
                layer.addFilter(.blur(radius: 5.5))
                for piece in pieces {
                    layer.fill(piece.path, with: .color(Style.glassRim))
                }
            }

            var fillCtx = ctx
            fillCtx.opacity = 0.09
            fillCtx.drawLayer { layer in
                for piece in pieces {
                    layer.fill(piece.path, with: .color(Style.glassFill))
                }
            }

            var rim = ctx
            rim.opacity = 0.65
            rim.drawLayer { layer in
                for piece in pieces {
                    layer.stroke(
                        piece.path,
                        with: .color(Style.glassRim),
                        style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round)
                    )
                }
                layer.blendMode = .destinationOut
                for piece in pieces {
                    layer.fill(piece.path, with: .color(.black))
                }
            }

            var silhouette = Path()
            for piece in pieces {
                silhouette.addPath(piece.path)
            }
            let pos = (time / 5.0).truncatingRemainder(dividingBy: 1.0)
            let stops: [Gradient.Stop] = [
                .init(color: .clear, location: max(0, pos - 0.22)),
                .init(color: Style.sheen.opacity(0.14), location: pos),
                .init(color: .clear, location: min(1, pos + 0.22)),
            ]
            ctx.fill(
                silhouette,
                with: .linearGradient(
                    Gradient(stops: stops),
                    startPoint: CGPoint(x: 0, y: 0),
                    endPoint: CGPoint(x: KnightArt.viewW, y: KnightArt.viewH)
                )
            )
        }
    }
}

// MARK: - Голо-клавиатура

private struct HoloKeyboardView: View {
    let tick: Int
    let smashPhase: Double

    var body: some View {
        Canvas { context, size in
            var ctx = context
            applyArtTransform(&ctx, size: size)

            let smashing = smashPhase >= 0 && smashPhase < 1
            let impact = smashing ? max(0, (smashPhase - 0.38) / 0.62) : 0

            if impact <= 0 {
                drawDeck(&ctx, dx: 0, dy: 0, rot: 0, half: nil)
            } else {
                drawDeck(&ctx, dx: -16 * impact, dy: 10 * impact, rot: -24 * impact, half: .left)
                drawDeck(&ctx, dx: 16 * impact, dy: 14 * impact, rot: 20 * impact, half: .right)

                if impact < 0.55 {
                    let sparkAlpha = 0.9 * (1 - impact / 0.55)
                    for i in 0..<5 {
                        let a = Double(i) * 0.9 + 0.4
                        let r1 = 3.0 + 8 * impact
                        let r2 = r1 + 5 + 6 * impact
                        var spark = Path()
                        spark.move(to: CGPoint(x: 30 + cos(a) * r1, y: 101 + sin(a) * r1 * 0.7))
                        spark.addLine(to: CGPoint(x: 30 + cos(a) * r2, y: 101 + sin(a) * r2 * 0.7))
                        ctx.stroke(
                            spark,
                            with: .color(Color.white.opacity(sparkAlpha)),
                            style: StrokeStyle(lineWidth: 1.3, lineCap: .round)
                        )
                    }
                }
            }
        }
    }

    private enum Half {
        case left, right
    }

    private func drawDeck(
        _ ctx: inout GraphicsContext, dx: Double, dy: Double, rot: Double, half: Half?
    ) {
        var local = ctx
        local.translateBy(x: 30 + dx, y: 104 + dy)
        local.rotate(by: .degrees(rot))
        local.translateBy(x: -30, y: -104)

        if let half {
            let clipRect = half == .left
                ? CGRect(x: -10, y: 90, width: 40, height: 30)
                : CGRect(x: 30, y: 90, width: 40, height: 30)
            local.clip(to: Path(clipRect))
        }

        let deck = Path(
            roundedRect: CGRect(x: 6, y: 97, width: 48, height: 14),
            cornerRadius: 4
        )
        local.fill(deck, with: .color(Color.black.opacity(0.55)))
        local.stroke(
            deck,
            with: .color(Style.holo.opacity(0.75)),
            style: StrokeStyle(lineWidth: 1.4)
        )

        let flash1 = (tick &* 2_654_435_761 &+ 7) % 12
        let flash2 = (tick &* 40_503 &+ 29) % 12
        var index = 0
        for row in 0..<2 {
            for col in 0..<6 {
                let cx = 12.0 + Double(col) * 7.4
                let cy = 101.0 + Double(row) * 6.2
                let key = Path(
                    roundedRect: CGRect(x: cx - 2.4, y: cy - 1.8, width: 4.8, height: 3.6),
                    cornerRadius: 1.2
                )
                if index == flash1 {
                    local.fill(key, with: .color(Color.white.opacity(0.95)))
                } else if index == flash2 {
                    local.fill(key, with: .color(Style.holo.opacity(0.6)))
                } else {
                    local.fill(key, with: .color(Style.holo.opacity(0.26)))
                }
                index += 1
            }
        }
    }
}

// MARK: - Эффекты: глаза, «z-z-z»

private struct KnightEffectsView: View {
    let status: DictationStatus
    let tick: Int
    let amp: Double
    let grabbed: GrabPart?

    var body: some View {
        Canvas { context, size in
            var ctx = context
            applyArtTransform(&ctx, size: size)

            let blinkPeriod = status == .recording ? 13 : 26
            let blinking = status != .unavailable && tick % blinkPeriod == 0
            if status != .unavailable && !blinking {
                let color: Color = status == .recording ? Style.eyeRed : Style.eyeWhite
                let widen: Double
                if status == .recording {
                    widen = 1.15 + 0.5 * amp
                } else if grabbed == .sword || grabbed == .cape {
                    widen = 0.55
                } else {
                    widen = 1.0
                }

                let near = scaledEye(KnightArt.eyeNear(), yScale: widen)
                let far = scaledEye(KnightArt.eyeFar(), yScale: widen)

                ctx.drawLayer { layer in
                    layer.addFilter(.blur(radius: 2.6))
                    layer.fill(near, with: .color(color.opacity(0.8)))
                    layer.fill(far, with: .color(color.opacity(0.7)))
                }
                ctx.fill(near, with: .color(color))
                ctx.fill(far, with: .color(color))
            }

            if status == .unavailable && tick % 14 < 8 {
                func zGlyph(at origin: CGPoint, size zs: CGFloat, alpha: Double) {
                    var z = Path()
                    z.move(to: origin)
                    z.addLine(to: CGPoint(x: origin.x + zs, y: origin.y))
                    z.addLine(to: CGPoint(x: origin.x, y: origin.y + zs))
                    z.addLine(to: CGPoint(x: origin.x + zs, y: origin.y + zs))
                    ctx.stroke(
                        z,
                        with: .color(Style.eyeWhite.opacity(alpha)),
                        style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round)
                    )
                }
                zGlyph(at: CGPoint(x: 76, y: 16), size: 4, alpha: 0.5)
                zGlyph(at: CGPoint(x: 83, y: 8), size: 5.5, alpha: 0.75)
            }
        }
    }

    private func scaledEye(_ path: Path, yScale: Double) -> Path {
        let box = path.boundingRect
        let transform = CGAffineTransform(translationX: 0, y: box.midY)
            .scaledBy(x: 1, y: yScale)
            .translatedBy(x: 0, y: -box.midY)
        return path.applying(transform)
    }
}
