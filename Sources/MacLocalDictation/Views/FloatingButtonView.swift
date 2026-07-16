import SwiftUI

// MARK: - Стиль и геометрия

private enum Style {
    static let ink = Color(red: 7 / 255, green: 8 / 255, blue: 11 / 255)
    static let halo = Color(red: 178 / 255, green: 209 / 255, blue: 242 / 255)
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
    static let legFrontPieces: Set<String> = ["legF", "footF"]
    static let legFrontPivot = CGPoint(x: 37, y: 83)
    static let legBackPieces: Set<String> = ["legB", "footB"]
    static let legBackPivot = CGPoint(x: 52, y: 83)
    static let headPieces: Set<String> = ["head", "earL", "earR", "maw", "teeth"]

    /// Центр масс фигуры (арт-координаты)
    static let centerOfMass = CGPoint(x: 50, y: 58)
}

enum KnightLayout {
    // Панель с запасом: вращение вокруг любой точки захвата
    // не должно обрезаться краем окна.
    static let panelW: CGFloat = 340
    static let panelH: CGFloat = 340
    static let artScaleValue: CGFloat = 0.92

    static func transform(for size: CGSize) -> (s: CGFloat, offset: CGPoint) {
        let s = artScaleValue
        return (
            s,
            CGPoint(
                x: (size.width - KnightArt.viewW * s) / 2,
                y: (size.height - KnightArt.viewH * s) / 2
            )
        )
    }

    static func viewPoint(art: CGPoint, in size: CGSize) -> CGPoint {
        let (s, o) = transform(for: size)
        return CGPoint(x: o.x + art.x * s, y: o.y + art.y * s)
    }

    static func unitPoint(art: CGPoint, in size: CGSize) -> UnitPoint {
        let p = viewPoint(art: art, in: size)
        return UnitPoint(x: p.x / size.width, y: p.y / size.height)
    }
}

private func applyArtTransform(_ context: inout GraphicsContext, size: CGSize) {
    let (s, offset) = KnightLayout.transform(for: size)
    context.translateBy(x: offset.x, y: offset.y)
    context.scaleBy(x: s, y: s)
}

// MARK: - Захват и физика

enum GrabPart: CaseIterable {
    case sword, cape, ear, nose, arm, legFront, legBack, body

    /// Точка подвеса (арт-координаты).
    var anchor: CGPoint {
        switch self {
        case .sword: CGPoint(x: 82, y: 20)
        case .cape: CGPoint(x: 66, y: 58)
        case .ear: CGPoint(x: 33, y: 8)
        case .nose: CGPoint(x: 9, y: 32)
        case .arm: CGPoint(x: 22, y: 92)
        case .legFront: CGPoint(x: 36, y: 100)
        case .legBack: CGPoint(x: 52, y: 99)
        case .body: Style.centerOfMass
        }
    }

    /// Схваченная конечность (растягивается к курсору) и точка её крепления к телу.
    var limb: (pieces: Set<String>, attach: CGPoint, stretch: Double)? {
        switch self {
        case .arm:
            (Style.armPieces, CGPoint(x: 24, y: 62), 13)
        case .legFront:
            (Style.legFrontPieces, CGPoint(x: 37, y: 84), 11)
        case .legBack:
            (Style.legBackPieces, CGPoint(x: 52, y: 84), 11)
        case .ear:
            (["earL"], CGPoint(x: 31, y: 17), 6)
        case .sword:
            (Style.swordPieces, CGPoint(x: 70, y: 47), 9)
        case .cape:
            (["cape"], CGPoint(x: 52, y: 45), 8)
        default:
            nil
        }
    }

    /// Угол равновесия: центр масс висит строго под точкой захвата.
    var equilibrium: Double {
        guard self != .body else {
            return 0
        }
        let v = CGPoint(
            x: Style.centerOfMass.x - anchor.x,
            y: Style.centerOfMass.y - anchor.y
        )
        return atan2(Double(v.x), Double(v.y)) * 180 / .pi
    }

    /// Смещение тела от точки захвата (конечность вытянулась).
    func bodyShift(pulse: Double) -> CGVector {
        guard let limb else {
            return .zero
        }
        let d = normalizedAwayFromAnchor()
        let ext = limb.stretch + pulse
        return CGVector(dx: d.dx * ext, dy: d.dy * ext)
    }

    private func normalizedAwayFromAnchor() -> CGVector {
        let v = CGVector(
            dx: Style.centerOfMass.x - anchor.x,
            dy: Style.centerOfMass.y - anchor.y
        )
        let len = max(hypot(v.dx, v.dy), 0.001)
        return CGVector(dx: v.dx / len, dy: v.dy / len)
    }
}

extension GrabPart {
    /// Параметры маятника (значения сохранены из исходной реализации).
    var pendulumSpec: PendulumSpec {
        switch self {
        case .sword:
            PendulumSpec(
                equilibrium: equilibrium, frequency: 3.2, damping: 1.3,
                drive: 0.055, clamp: nil, resists: true
            )
        case .ear:
            PendulumSpec(
                equilibrium: equilibrium, frequency: 3.6, damping: 1.2,
                drive: 0.060, clamp: nil, resists: true
            )
        case .nose:
            PendulumSpec(
                equilibrium: equilibrium, frequency: 3.4, damping: 1.2,
                drive: 0.060, clamp: nil, resists: true
            )
        case .arm:
            PendulumSpec(
                equilibrium: equilibrium, frequency: 3.8, damping: 1.1,
                drive: 0.070, clamp: nil, resists: true
            )
        case .legFront, .legBack:
            PendulumSpec(
                equilibrium: equilibrium, frequency: 3.6, damping: 1.1,
                drive: 0.070, clamp: nil, resists: true
            )
        case .cape:
            PendulumSpec(
                equilibrium: equilibrium, frequency: 4.6, damping: 0.9,
                drive: 0.085, clamp: nil, resists: true
            )
        case .body:
            PendulumSpec(
                equilibrium: 0, frequency: 9.5, damping: 5.5,
                drive: 0.030, clamp: -12...12, resists: false
            )
        }
    }
}

// MARK: - Главный вид

struct KnightButtonView: View {
    @ObservedObject var model: DictationController
    let motion: PetMotion
    let onDragChanged: (CGSize) -> Void
    let onDragEnded: () -> Void

    @State private var isHovering = false
    @State private var isDragging = false
    @State private var grabPart: GrabPart = .body
    @State private var smashStart: Date?

    private var panelSize: CGSize {
        CGSize(width: KnightLayout.panelW, height: KnightLayout.panelH)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 45.0)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let tick = Int(time / 0.12)
            let smashPhase = currentSmashPhase(now: timeline.date)
            let smashing = smashPhase >= 0 && smashPhase < 1
            let cloaked = model.status == .idle && !isHovering && !isDragging
                && !smashing && !motion.isFlying
            let amp = model.status == .recording ? min(1, motion.micLevel * 1.15) : 0
            let pendulum = motion.step(now: time, spec: isDragging ? grabPart.pendulumSpec : nil)
            let grabbed: GrabPart? = isDragging ? grabPart : nil

            let rotation = totalRotation(pendulum: pendulum, time: time, smashPhase: smashPhase)
            let shake = smashShake(phase: smashPhase, time: time)

            let _ = motion.setCloaked(cloaked)

            ZStack {
                if model.status == .recording {
                    RecordingAuraView(amp: amp, time: time)
                }

                SolidKnightView(
                    typing: model.status == .transcribing,
                    tick: tick,
                    time: time,
                    smashPhase: smashPhase,
                    grabbed: grabbed,
                    flightStyle: motion.flightStyle,
                    bodyAngle: pendulum
                )
                .opacity(cloaked ? 0 : (model.status == .unavailable ? 0.5 : 1))

                GlassSpecularView(time: time)
                    .opacity(cloaked ? 1 : 0)

                HoloKeyboardView(tick: tick, smashPhase: smashPhase)
                    .opacity(keyboardOpacity(smashPhase: smashPhase))
                    .offset(y: model.status == .transcribing || smashing ? 0 : 6)

                if model.status == .transcribing {
                    TypingArmOverlayView(tick: tick)
                }

                KnightEffectsView(
                    status: model.status,
                    tick: tick,
                    time: time,
                    amp: amp,
                    grabbed: grabbed,
                    squash: motion.squash,
                    burstAge: time - motion.burstTime,
                    burstPoint: motion.burstPoint
                )
            }
            .scaleEffect(
                x: 1 - 0.20 * motion.squash,
                y: 1 + 0.14 * motion.squash
            )
            .rotationEffect(.degrees(rotation), anchor: rotationAnchor)
            .offset(x: shake.width + bodyResistanceOffset.width,
                    y: shake.height + bodyResistanceOffset.height)
            .animation(.easeInOut(duration: 0.35), value: cloaked)
            .animation(.easeInOut(duration: 0.25), value: model.status)
        }
        .frame(width: KnightLayout.panelW, height: KnightLayout.panelH)
        .scaleEffect(isDragging ? 1.04 : (isHovering ? 1.02 : 1))
        .animation(.spring(response: 0.24, dampingFraction: 0.72), value: isHovering)
        .animation(.spring(response: 0.24, dampingFraction: 0.72), value: isDragging)
        .contentShape(KnightHitShape())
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

    private func totalRotation(pendulum: Double, time: Double, smashPhase: Double) -> Double {
        if motion.isFlying {
            var r = motion.tumbleAngle
            if motion.flightStyle == .glide {
                r += 6 * sin(time * 3.4)
            }
            return r
        }
        var r = pendulum
        // аниме-замах: тело подаётся назад перед ударом
        if smashPhase >= 0 && smashPhase < 1 {
            if smashPhase < 0.25 {
                r += -9 * (smashPhase / 0.25)
            } else if smashPhase < 0.55 {
                r += -9 + 15 * ((smashPhase - 0.25) / 0.30)
            } else {
                r += 6 * (1 - (smashPhase - 0.55) / 0.45)
            }
        }
        return r
    }

    private func smashShake(phase: Double, time: Double) -> CGSize {
        guard phase > 0.40, phase < 0.62 else {
            return .zero
        }
        let a = 4.0 * (1 - (phase - 0.40) / 0.22)
        return CGSize(width: sin(time * 95) * a, height: cos(time * 83) * a * 0.6)
    }

    private func currentSmashPhase(now: Date) -> Double {
        guard let start = smashStart else {
            return -1
        }
        let p = now.timeIntervalSince(start) / 0.9
        return p > 1 ? -1 : max(0, p)
    }

    private func keyboardOpacity(smashPhase: Double) -> Double {
        if model.status == .transcribing {
            return 1
        }
        if smashPhase >= 0 && smashPhase < 1 {
            return max(0, 1 - smashPhase * 1.4)
        }
        return 0
    }

    private var bodyResistanceOffset: CGSize {
        guard isDragging, grabPart == .body else {
            return .zero
        }
        let dx = min(max(-motion.dragVelocityX * 0.004, -6), 6)
        let dy = min(max(motion.dragVelocityY * 0.004, -6), 6)
        return CGSize(width: dx, height: dy)
    }

    private var rotationAnchor: UnitPoint {
        if motion.isFlying {
            return .center
        }
        return KnightLayout.unitPoint(art: grabPart.anchor, in: panelSize)
    }

    /// Определяем, за что схватили: уши/нос/меч/лапа/ноги/плащ/тело.
    private func hitTest(_ point: CGPoint) -> GrabPart {
        let (s, offset) = KnightLayout.transform(for: panelSize)
        let art = CGPoint(x: (point.x - offset.x) / s, y: (point.y - offset.y) / s)
        let pieces = KnightArt.pieces

        func contains(_ names: Set<String>, inset: CGFloat = 0) -> Bool {
            for piece in pieces where names.contains(piece.name) {
                if inset != 0 {
                    if piece.path.boundingRect.insetBy(dx: -inset, dy: -inset).contains(art) {
                        return true
                    }
                } else if piece.path.contains(art) {
                    return true
                }
            }
            return false
        }

        // нос — кончик морды
        if CGRect(x: 2, y: 24, width: 14, height: 16).contains(art) {
            return .nose
        }
        if contains(["earL", "earR"], inset: 3) {
            return .ear
        }
        if contains(Style.swordPieces) {
            return .sword
        }
        if contains(Style.armPieces, inset: 2) {
            return .arm
        }
        if contains(Style.legFrontPieces, inset: 2), art.y > 88 {
            return .legFront
        }
        if contains(Style.legBackPieces, inset: 2), art.y > 88 {
            return .legBack
        }
        if contains(["cape"]) {
            return .cape
        }
        return .body
    }
}

private struct KnightHitShape: Shape {
    func path(in rect: CGRect) -> Path {
        let (s, o) = KnightLayout.transform(for: rect.size)
        return Path(
            CGRect(
                x: o.x + 2 * s,
                y: o.y - 2 * s,
                width: 96 * s,
                height: 114 * s
            )
        )
    }
}

// MARK: - Позы: трансформированные пути для всех слоёв

private struct PosedPiece {
    let piece: KnightArt.Piece
    let path: Path
}

private func rotationTransform(_ degrees: Double, around pivot: CGPoint) -> CGAffineTransform {
    CGAffineTransform(translationX: pivot.x, y: pivot.y)
        .rotated(by: degrees * .pi / 180)
        .translatedBy(x: -pivot.x, y: -pivot.y)
}

private struct KnightPose {
    var arm: Double = 0
    var legFront: Double = 0
    var legBack: Double = 0
    var sword: Double = 0
    var capeStretch: Double = 0
    var capeAngle: Double = 0

    /// Захваченная конечность: тянется к точке захвата, тело провисает.
    var grabbedLimb: Set<String> = []
    var limbTransform: CGAffineTransform = .identity
    var bodyShift: CGVector = .zero

    /// Конечность между якорем (курсор) и креплением на теле:
    /// поворот+растяжение так, чтобы остаться прикреплённой к сдвинутому телу.
    static func limbStretchTransform(
        anchor: CGPoint, attach: CGPoint, shift: CGVector
    ) -> CGAffineTransform {
        let old = CGVector(dx: attach.x - anchor.x, dy: attach.y - anchor.y)
        let new = CGVector(dx: old.dx + shift.dx, dy: old.dy + shift.dy)
        let oldLen = max(hypot(old.dx, old.dy), 0.001)
        let newLen = hypot(new.dx, new.dy)
        let scale = newLen / oldLen
        let delta = atan2(new.dy, new.dx) - atan2(old.dy, old.dx)
        return CGAffineTransform(translationX: anchor.x, y: anchor.y)
            .rotated(by: delta)
            .scaledBy(x: scale, y: scale)
            .translatedBy(x: -anchor.x, y: -anchor.y)
    }

    private func localTransform(for name: String) -> CGAffineTransform? {
        if Style.armPieces.contains(name), arm != 0 {
            return rotationTransform(arm, around: Style.armPivot)
        }
        if Style.legFrontPieces.contains(name), legFront != 0 {
            return rotationTransform(legFront, around: Style.legFrontPivot)
        }
        if Style.legBackPieces.contains(name), legBack != 0 {
            return rotationTransform(legBack, around: Style.legBackPivot)
        }
        if Style.swordPieces.contains(name), sword != 0 {
            return rotationTransform(sword, around: Style.swordPivot)
        }
        if name == "cape" {
            var t = CGAffineTransform.identity
            if capeStretch > 0 {
                t = CGAffineTransform(translationX: 60, y: 46)
                    .scaledBy(x: 1 + 0.06 * capeStretch, y: 1 + 0.20 * capeStretch)
                    .translatedBy(x: -60, y: -46)
            }
            if capeAngle != 0 {
                t = t.concatenating(rotationTransform(capeAngle, around: CGPoint(x: 60, y: 46)))
            }
            return t.isIdentity ? nil : t
        }
        return nil
    }

    func apply(to pieces: [KnightArt.Piece]) -> [PosedPiece] {
        let shiftT = CGAffineTransform(translationX: bodyShift.dx, y: bodyShift.dy)
        let hasShift = bodyShift.dx != 0 || bodyShift.dy != 0

        return pieces.map { piece in
            // схваченная конечность: только растяжение к якорю
            if grabbedLimb.contains(piece.name) {
                return PosedPiece(piece: piece, path: piece.path.applying(limbTransform))
            }
            var t = localTransform(for: piece.name) ?? .identity
            if hasShift {
                t = t.concatenating(shiftT)
            }
            if t.isIdentity {
                return PosedPiece(piece: piece, path: piece.path)
            }
            return PosedPiece(piece: piece, path: piece.path.applying(t))
        }
    }
}

// MARK: - Красная аура записи (реагирует на реальный голос)

private struct RecordingAuraView: View {
    let amp: Double
    let time: Double

    var body: some View {
        Canvas { context, size in
            var ctx = context
            applyArtTransform(&ctx, size: size)
            let pieces = KnightArt.pieces.filter { $0.glassVisible }
            let pulse = 0.5 + 0.5 * sin(time * 4.2)
            let power = 0.18 + 0.82 * (0.75 * amp + 0.25 * pulse * amp + 0.10 * pulse)

            // широкий ореол вокруг всего силуэта
            var outer = ctx
            outer.opacity = 0.55 * power
            outer.translateBy(x: 50, y: 58)
            outer.scaleBy(x: 1.13 + 0.06 * amp, y: 1.13 + 0.06 * amp)
            outer.translateBy(x: -50, y: -58)
            outer.drawLayer { layer in
                layer.addFilter(.blur(radius: 12 + 8 * amp))
                for piece in pieces {
                    layer.fill(piece.path, with: .color(Style.eyeRed))
                }
            }

            // усиленное свечение вокруг головы
            var headGlow = ctx
            headGlow.opacity = 0.65 * power
            headGlow.translateBy(x: 43, y: 30)
            headGlow.scaleBy(x: 1.24 + 0.08 * amp, y: 1.24 + 0.08 * amp)
            headGlow.translateBy(x: -43, y: -30)
            headGlow.drawLayer { layer in
                layer.addFilter(.blur(radius: 15 + 9 * amp))
                for piece in KnightArt.pieces where Style.headPieces.contains(piece.name) {
                    layer.fill(piece.path, with: .color(Style.eyeRed))
                }
            }

            // яркая ближняя кромка
            var inner = ctx
            inner.opacity = 0.60 * power
            inner.drawLayer { layer in
                layer.addFilter(.blur(radius: 4.5))
                for piece in pieces {
                    layer.stroke(
                        piece.path,
                        with: .color(Style.eyeRed),
                        style: StrokeStyle(lineWidth: 3.2, lineJoin: .round)
                    )
                }
                layer.blendMode = .destinationOut
                for piece in pieces {
                    layer.fill(piece.path, with: .color(.black))
                }
            }
        }
    }
}

// MARK: - Сплошной рыцарь

private struct SolidKnightView: View {
    let typing: Bool
    let tick: Int
    let time: Double
    let smashPhase: Double
    let grabbed: GrabPart?
    let flightStyle: FlightStyle
    let bodyAngle: Double

    var body: some View {
        Canvas { context, size in
            var ctx = context
            applyArtTransform(&ctx, size: size)

            let smashing = smashPhase >= 0 && smashPhase < 1
            var pose = currentPose()
            if smashing {
                pose.sword = swordSwingAngle(smashPhase)
            }
            let posed = pose.apply(to: KnightArt.pieces)

            // красный след взмаха + слэш-полумесяц (за фигурой)
            if smashing {
                drawSlash(&ctx, swing: pose.sword, phase: smashPhase)
            }

            // стикерный кант по актуальному (позированному) силуэту
            var haloCtx = ctx
            haloCtx.opacity = 0.16
            haloCtx.drawLayer { layer in
                for item in posed {
                    layer.stroke(
                        item.path,
                        with: .color(Style.halo),
                        style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round)
                    )
                }
                layer.blendMode = .destinationOut
                for item in posed {
                    layer.fill(item.path, with: .color(.black))
                }
            }

            for item in posed {
                let box = item.path.boundingRect
                ctx.fill(
                    item.path,
                    with: .linearGradient(
                        Gradient(colors: [item.piece.top, item.piece.base]),
                        startPoint: CGPoint(x: box.midX, y: box.minY),
                        endPoint: CGPoint(x: box.midX, y: box.maxY)
                    )
                )
                if item.piece.gloss > 0 {
                    ctx.fill(item.path, with: .color(Style.gloss.opacity(item.piece.gloss * 0.5)))
                }
                ctx.stroke(
                    item.path,
                    with: .color(Style.ink),
                    style: StrokeStyle(lineWidth: 1.8, lineJoin: .round)
                )
            }

            ctx.fill(KnightArt.coreSeam(), with: .color(Style.core.opacity(0.9)))
        }
    }

    private func currentPose() -> KnightPose {
        var pose = KnightPose()

        switch flightStyle {
        case .ballistic:
            pose.legFront = 20 * sin(time * 12)
            pose.legBack = -20 * sin(time * 12 + 1.0)
            pose.arm = 32 * sin(time * 10)
            pose.capeAngle = 7 * sin(time * 11)
            return pose
        case .cling:
            // прижался к стене: ноги поджаты, рука упирается
            pose.legFront = 28
            pose.legBack = 20
            pose.arm = -34
            return pose
        case .glide:
            // планирует: ровный корпус, плащ полощется
            pose.legFront = 4 * sin(time * 5)
            pose.legBack = -4 * sin(time * 5 + 0.5)
            pose.arm = 16
            pose.capeAngle = 9 * sin(time * 7)
            return pose
        case .none:
            break
        }

        if typing {
            pose.arm = tick % 2 == 0 ? -14 : -6
            return pose
        }

        // Захват: конечность отрывается от тела и тянется к курсору
        if let grabbed {
            let pulse = 2.5 * sin(time * 6)
            let shift = grabbed.bodyShift(pulse: pulse)
            pose.bodyShift = shift
            if let limb = grabbed.limb {
                pose.grabbedLimb = limb.pieces
                pose.limbTransform = KnightPose.limbStretchTransform(
                    anchor: grabbed.anchor,
                    attach: limb.attach,
                    shift: shift
                )
            }
        }

        switch grabbed {
        case .sword:
            pose.arm = -48
            pose.legFront = 16 * sin(time * 9)
            pose.legBack = -16 * sin(time * 9 + 0.9)
        case .ear, .nose:
            pose.arm = 28 * sin(time * 8)
            pose.legFront = 18 * sin(time * 10)
            pose.legBack = -18 * sin(time * 10 + 0.7)
        case .arm:
            pose.legFront = 14 * sin(time * 8)
            pose.legBack = -14 * sin(time * 8 + 0.8)
        case .legFront:
            pose.legBack = -22 * sin(time * 9).magnitude - 6
            pose.arm = 30 * sin(time * 9)
        case .legBack:
            pose.legFront = 22 * sin(time * 9).magnitude + 6
            pose.arm = 30 * sin(time * 9)
        case .cape:
            pose.capeStretch = 1
            pose.arm = -0.25 * bodyAngle
            pose.legFront = -0.32 * bodyAngle + 5 * sin(time * 2.7)
            pose.legBack = -0.24 * bodyAngle + 4 * sin(time * 2.7 + 0.6)
        case .body:
            pose.legFront = 4 * sin(time * 7)
            pose.legBack = -3 * sin(time * 7 + 0.5)
        case nil:
            break
        }
        return pose
    }

    // Аниме-слэш: полумесяц за клинком + красный след
    private func drawSlash(_ ctx: inout GraphicsContext, swing: Double, phase: Double) {
        guard phase > 0.24 else {
            return
        }
        let fade: Double = phase < 0.60 ? 1.0 : max(0, 1 - (phase - 0.60) / 0.30)
        guard fade > 0 else {
            return
        }

        // направление лезвия в базовой позе: от pivot к кончику (96, 6)
        let baseTip = atan2(6.0 - Style.swordPivot.y, 96.0 - Style.swordPivot.x) * 180 / .pi
        let bladeAngle = baseTip + swing
        let sweepStart = bladeAngle - min(150, max(30, swing + 22))

        var crescent = Path()
        crescent.addArc(
            center: Style.swordPivot,
            radius: 58,
            startAngle: .degrees(sweepStart),
            endAngle: .degrees(bladeAngle),
            clockwise: false
        )
        crescent.addArc(
            center: Style.swordPivot,
            radius: 30,
            startAngle: .degrees(bladeAngle),
            endAngle: .degrees(sweepStart),
            clockwise: true
        )
        crescent.closeSubpath()

        var slash = ctx
        slash.drawLayer { layer in
            layer.addFilter(.blur(radius: 2.5))
            layer.fill(crescent, with: .color(Style.eyeRed.opacity(0.34 * fade)))
        }

        // белое остриё дуги
        var arcEdge = Path()
        arcEdge.addArc(
            center: Style.swordPivot,
            radius: 56,
            startAngle: .degrees(bladeAngle - 34),
            endAngle: .degrees(bladeAngle),
            clockwise: false
        )
        var edge = ctx
        edge.drawLayer { layer in
            layer.addFilter(.blur(radius: 1.2))
            layer.stroke(
                arcEdge,
                with: .color(Color.white.opacity(0.75 * fade)),
                style: StrokeStyle(lineWidth: 2.6, lineCap: .round)
            )
        }

        // призрачные копии клинка
        guard let swordPath = KnightArt.pieces.first(where: { $0.name == "sword" })?.path else {
            return
        }
        var trail = ctx
        trail.drawLayer { layer in
            layer.addFilter(.blur(radius: 1.6))
            for i in 1...6 {
                let ghost = swing - Double(i) * 11
                if ghost < -30 {
                    continue
                }
                let t = rotationTransform(ghost, around: Style.swordPivot)
                let alpha = 0.26 * (1 - Double(i) / 7) * fade
                layer.fill(swordPath.applying(t), with: .color(Style.eyeRed.opacity(alpha)))
            }
        }
    }

    private func swordSwingAngle(_ p: Double) -> Double {
        if p < 0.25 {
            // медленный замах
            let q = p / 0.25
            return -34 * q * q
        }
        if p < 0.42 {
            // молниеносный удар
            let q = (p - 0.25) / 0.17
            let eased = 1 - pow(1 - q, 2.2)
            return -34 + 216 * eased
        }
        if p < 0.62 {
            return 182
        }
        // возврат на плечо
        let q = (p - 0.62) / 0.38
        let eased = q * q * (3 - 2 * q)
        return 182 - 182 * eased
    }
}

// MARK: - Инвиз: прозрачное стекло + плавный бегущий блик

private struct GlassSpecularView: View {
    let time: Double

    var body: some View {
        Canvas { context, size in
            var ctx = context
            applyArtTransform(&ctx, size: size)
            let pieces = KnightArt.pieces.filter { $0.glassVisible }

            var silhouette = Path()
            for piece in pieces {
                silhouette.addPath(piece.path)
            }
            ctx.clip(to: silhouette)

            // еле заметная плёнка — просто чтобы стекло читалось
            ctx.fill(silhouette, with: .color(Color.white.opacity(0.03)))

            // плавный диагональный блик, бегущий по фигуре
            let pos = (time / 4.2).truncatingRemainder(dividingBy: 1.0)
            let stops: [Gradient.Stop] = [
                .init(color: .clear, location: max(0, pos - 0.16)),
                .init(color: Style.sheen.opacity(0.18), location: pos),
                .init(color: .clear, location: min(1, pos + 0.16)),
            ]
            ctx.fill(
                silhouette,
                with: .linearGradient(
                    Gradient(stops: stops),
                    startPoint: CGPoint(x: 0, y: 0),
                    endPoint: CGPoint(x: KnightArt.viewW, y: KnightArt.viewH)
                )
            )

            // лёгкое ползущее псевдо-преломление
            let drift = sin(time * 0.6) * 8
            var streak = Path()
            streak.move(to: CGPoint(x: 18 + drift, y: 18))
            streak.addCurve(
                to: CGPoint(x: 66 + drift, y: 96),
                control1: CGPoint(x: 46 + drift, y: 34),
                control2: CGPoint(x: 42 + drift, y: 72)
            )
            ctx.stroke(
                streak,
                with: .color(Color.white.opacity(0.06)),
                style: StrokeStyle(lineWidth: 6, lineCap: .round)
            )
        }
    }
}

// MARK: - Голо-клавиатура + осколки

private struct HoloKeyboardView: View {
    let tick: Int
    let smashPhase: Double

    var body: some View {
        Canvas { context, size in
            var ctx = context
            applyArtTransform(&ctx, size: size)

            let smashing = smashPhase >= 0 && smashPhase < 1
            let impact = smashing ? max(0, (smashPhase - 0.40) / 0.60) : 0

            if impact <= 0 {
                drawDeck(&ctx, dx: 0, dy: 0, rot: 0, half: nil)
            } else {
                drawDeck(&ctx, dx: -20 * impact, dy: 12 * impact, rot: -30 * impact, half: .left)
                drawDeck(&ctx, dx: 20 * impact, dy: 17 * impact, rot: 26 * impact, half: .right)

                // вспышка в момент удара
                if impact < 0.22 {
                    let flashAlpha = 0.85 * (1 - impact / 0.22)
                    var flash = ctx
                    flash.drawLayer { layer in
                        layer.addFilter(.blur(radius: 6))
                        layer.fill(
                            Path(ellipseIn: CGRect(x: 16, y: 92, width: 28, height: 18)),
                            with: .color(Color.white.opacity(flashAlpha))
                        )
                    }
                }

                // осколки-клавиши разлетаются
                let t = Double(impact)
                let shards: [(Double, Double, Double)] = [
                    (-1.9, -2.6, 34), (-1.1, -3.3, -22), (-0.3, -2.9, 48),
                    (0.5, -3.4, -38), (1.3, -2.7, 26), (2.0, -2.2, -30),
                ]
                let shardAlpha = max(0, 0.9 - t * 1.1)
                if shardAlpha > 0 {
                    for (vx, vy, spin) in shards {
                        let px = 30 + vx * 30 * t
                        let py = 101 + vy * 26 * t + 60 * t * t
                        var local = ctx
                        local.translateBy(x: px, y: py)
                        local.rotate(by: .degrees(spin * t * 6))
                        local.fill(
                            Path(roundedRect: CGRect(x: -2.2, y: -1.6, width: 4.4, height: 3.2), cornerRadius: 1),
                            with: .color(Style.holo.opacity(shardAlpha))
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

        let flash1 = (((tick &* 2_654_435_761 &+ 7) % 12) + 12) % 12
        let flash2 = (((tick &* 40_503 &+ 29) % 12) + 12) % 12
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

// MARK: - Рука поверх клавиатуры

private struct TypingArmOverlayView: View {
    let tick: Int

    var body: some View {
        Canvas { context, size in
            var ctx = context
            applyArtTransform(&ctx, size: size)

            let angle: Double = tick % 2 == 0 ? -14 : -6
            let t = rotationTransform(angle, around: Style.armPivot)

            for piece in KnightArt.pieces where Style.armPieces.contains(piece.name) {
                let path = piece.path.applying(t)
                let box = path.boundingRect
                ctx.fill(
                    path,
                    with: .linearGradient(
                        Gradient(colors: [piece.top, piece.base]),
                        startPoint: CGPoint(x: box.midX, y: box.minY),
                        endPoint: CGPoint(x: box.midX, y: box.maxY)
                    )
                )
                ctx.stroke(
                    path,
                    with: .color(Style.ink),
                    style: StrokeStyle(lineWidth: 1.8, lineJoin: .round)
                )
            }
        }
    }
}

// MARK: - Эффекты: глаза, «z-z-z»

private struct KnightEffectsView: View {
    let status: DictationStatus
    let tick: Int
    let time: Double
    let amp: Double
    let grabbed: GrabPart?
    let squash: Double
    let burstAge: Double
    let burstPoint: CGPoint

    var body: some View {
        Canvas { context, size in
            var ctx = context
            applyArtTransform(&ctx, size: size)

            // вспышка чакры: расходящееся кольцо
            if burstAge >= 0 && burstAge < 0.38 {
                let t = burstAge / 0.38
                let radius = 6 + 24 * t
                let alpha = 0.75 * (1 - t)
                var ring = Path()
                ring.addArc(
                    center: burstPoint,
                    radius: radius,
                    startAngle: .degrees(0),
                    endAngle: .degrees(360),
                    clockwise: false
                )
                ctx.stroke(
                    ring,
                    with: .color(Color.white.opacity(alpha)),
                    style: StrokeStyle(lineWidth: 2.2 * (1 - t) + 0.6)
                )
            }

            let blinkPeriod = status == .recording ? 13 : 26
            let blinking = status != .unavailable && tick % blinkPeriod == 0
            if status != .unavailable && !blinking {
                let color: Color = status == .recording ? Style.eyeRed : Style.eyeWhite
                let widen: Double
                if status == .recording {
                    widen = 1.1 + 0.6 * amp
                } else if squash > 0.25 {
                    widen = 0.4
                } else if grabbed != nil && grabbed != .body {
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
