import SwiftUI

// Кудряш — спрайтовый пэт: каждое состояние рисуется кадром 1:1
// с утверждённых листов B (стойка), C (физика) и D (печать).
// Физика (маятник, броски, стены) — общая с рыцарем через PetMotion.

// MARK: - Геометрия

enum BuddyLayout {
    // Панель с запасом: вращение вокруг любой точки захвата (щиколотка,
    // волосы) не должно обрезаться краем окна.
    static let panelW: CGFloat = 510
    static let panelH: CGFloat = 510
    static let artScaleValue: CGFloat = 1.25

    static func transform(for size: CGSize) -> (s: CGFloat, offset: CGPoint) {
        let s = artScaleValue
        return (
            s,
            CGPoint(
                x: (size.width - BuddyArt.viewW * s) / 2,
                y: (size.height - BuddyArt.viewH * s) / 2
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
    let (s, offset) = BuddyLayout.transform(for: size)
    context.translateBy(x: offset.x, y: offset.y)
    context.scaleBy(x: s, y: s)
}

private enum BuddyPalette {
    static let aura = Color(red: 90 / 255, green: 169 / 255, blue: 255 / 255)
    static let eyeGlow = Color(red: 73 / 255, green: 198 / 255, blue: 255 / 255)
    static let holoBright = Color(red: 201 / 255, green: 242 / 255, blue: 255 / 255)
    static let sheen = Color(red: 235 / 255, green: 245 / 255, blue: 255 / 255)

    /// Центр масс фигуры (арт-координаты фронтального спрайта).
    static let centerOfMass = CGPoint(x: 55, y: 66)
    /// Глаза фронтального спрайта (арт-координаты).
    static let eyeL = CGPoint(x: 50.7, y: 42)
    static let eyeR = CGPoint(x: 59.3, y: 42)
}

// MARK: - Захват

enum BuddyGrabPart: CaseIterable {
    case hair, phones, hemL, hemR, handL, handR, ankleL, ankleR, body

    /// Точка подвеса (арт-координаты фронтального спрайта).
    var anchor: CGPoint {
        switch self {
        case .hair: CGPoint(x: 55, y: 8)
        case .phones: CGPoint(x: 55, y: 56)
        case .hemL: CGPoint(x: 41, y: 88)
        case .hemR: CGPoint(x: 69, y: 88)
        case .handL: CGPoint(x: 33, y: 99)
        case .handR: CGPoint(x: 77, y: 99)
        case .ankleL: CGPoint(x: 46, y: 122)
        case .ankleR: CGPoint(x: 64, y: 122)
        case .body: BuddyPalette.centerOfMass
        }
    }

    /// Угол равновесия: центр масс висит строго под точкой захвата.
    var equilibrium: Double {
        guard self != .body else {
            return 0
        }
        let v = CGPoint(
            x: BuddyPalette.centerOfMass.x - anchor.x,
            y: BuddyPalette.centerOfMass.y - anchor.y
        )
        return atan2(Double(v.x), Double(v.y)) * 180 / .pi
    }

    /// Спрайтовая поза виса с листа C (если есть) и её зеркальность.
    var hangSprite: (kind: BuddySpriteKind, mirrored: Bool)? {
        switch self {
        case .handL, .hemL: (.hangArm, true)
        case .handR, .hemR: (.hangArm, false)
        case .hair: (.hangArm, false)
        case .ankleL: (.hangLeg, false)
        case .ankleR: (.hangLeg, true)
        default: nil
        }
    }

    var pendulumSpec: PendulumSpec {
        switch self {
        case .hair:
            PendulumSpec(
                equilibrium: equilibrium, frequency: 3.4, damping: 1.2,
                drive: 0.060, clamp: nil, resists: true, freeSpin: true
            )
        case .phones:
            PendulumSpec(
                equilibrium: equilibrium, frequency: 6.0, damping: 2.2,
                drive: 0.045, clamp: nil, resists: true
            )
        case .hemL, .hemR:
            PendulumSpec(
                equilibrium: equilibrium, frequency: 4.6, damping: 0.9,
                drive: 0.085, clamp: nil, resists: true
            )
        case .handL, .handR:
            PendulumSpec(
                equilibrium: equilibrium, frequency: 3.8, damping: 1.1,
                drive: 0.070, clamp: nil, resists: true
            )
        case .ankleL, .ankleR:
            PendulumSpec(
                equilibrium: equilibrium, frequency: 3.6, damping: 1.1,
                drive: 0.070, clamp: nil, resists: true, freeSpin: true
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

struct BuddyButtonView: View {
    @ObservedObject var model: DictationController
    let motion: PetMotion
    let onDragChanged: (CGSize) -> Void
    let onDragEnded: () -> Void

    @State private var isHovering = false
    @State private var isDragging = false
    @State private var grabPart: BuddyGrabPart = .body
    @State private var materializeStart: Date?
    @State private var dissolveStart: Date?
    @State private var recordStart: Date?

    private var panelSize: CGSize {
        CGSize(width: BuddyLayout.panelW, height: BuddyLayout.panelH)
    }

    @State private var isPaused = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 45.0, paused: isPaused)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let tick = Int(time / 0.12)
            let matPhase = currentMaterialize(now: timeline.date)
            let disPhase = currentDissolve(now: timeline.date)
            let dissolving = disPhase >= 0 && disPhase < 1
            let seqActive = motion.activeSeq != nil
            let cloaked = model.status == .idle && !isHovering && !isDragging
                && !dissolving && !motion.isFlying && !seqActive
            let amp = model.status == .recording ? min(1, motion.micLevel * 1.15) : 0
            let pendulum = motion.step(now: time, spec: isDragging ? grabPart.pendulumSpec : nil)
            let grabbed: BuddyGrabPart? = isDragging ? grabPart : nil

            let rotation = totalRotation(pendulum: pendulum, time: time)

            let _ = motion.setCloaked(cloaked)

            ZStack {
                if model.status == .recording {
                    BuddyAuraView(amp: amp, time: time)
                }

                // остаточное свечение записи, «перетекающее» в клавиатуру
                if matPhase >= 0 && matPhase < 0.5 {
                    BuddyAuraView(amp: 0.4, time: time)
                        .opacity(1 - matPhase * 2)
                }

                BuddySpriteBodyView(
                    status: model.status,
                    tick: tick,
                    time: time,
                    grabbed: grabbed,
                    motion: motion,
                    matPhase: matPhase,
                    disPhase: disPhase,
                    pendulum: pendulum,
                    recElapsed: recordStart.map { timeline.date.timeIntervalSince($0) } ?? -1,
                    amp: amp
                )
                .opacity(cloaked ? 0 : (model.status == .unavailable ? 0.5 : 1))

                BuddyGlassView(time: time)
                    .opacity(cloaked ? 1 : 0)

                BuddyEffectsView(
                    status: model.status,
                    tick: tick,
                    time: time,
                    amp: amp,
                    burstAge: time - motion.burstTime,
                    burstPoint: motion.burstPoint
                )
            }
            .scaleEffect(
                x: 1 - 0.20 * motion.squash,
                y: 1 + 0.14 * motion.squash
            )
            .rotationEffect(.degrees(rotation), anchor: rotationAnchor)
            .offset(bodyResistanceOffset)
            .animation(.easeInOut(duration: 0.35), value: cloaked)
            .animation(.easeInOut(duration: 0.25), value: model.status)
            .onChange(of: cloaked) { _, nowCloaked in
                // в «инвизе» таймлайн останавливается — пэт не греет систему
                // и не деградирует при долгой работе
                isPaused = nowCloaked
            }
        }
        .frame(width: BuddyLayout.panelW, height: BuddyLayout.panelH)
        .scaleEffect(isDragging ? 1.04 : (isHovering ? 1.02 : 1))
        .animation(.spring(response: 0.24, dampingFraction: 0.72), value: isHovering)
        .animation(.spring(response: 0.24, dampingFraction: 0.72), value: isDragging)
        .contentShape(BuddyHitShape())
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
                        switch grabPart {
                        case .handL, .handR, .hair, .hemL, .hemR:
                            motion.startSeq("e5a")
                        case .ankleL, .ankleR:
                            motion.startSeq("e5l")
                        default:
                            motion.clearSeq()
                        }
                    }
                    onDragChanged(value.translation)
                }
                .onEnded { _ in
                    isDragging = false
                    onDragEnded()
                }
        )
        .onChange(of: model.status) { oldStatus, newStatus in
            if newStatus == .transcribing && oldStatus != .transcribing {
                materializeStart = Date()
                dissolveStart = nil
            }
            if oldStatus == .transcribing && newStatus != .transcribing {
                dissolveStart = Date()
                materializeStart = nil
            }
            if newStatus == .recording {
                recordStart = Date()
            }
            if oldStatus == .recording && newStatus != .transcribing {
                // запись отменена: чашка возвращается на шею
                motion.startSeq("e7o")
            }
        }
        .help(model.status.title)
    }

    /// -1 — не идёт; 0…1 — прогресс сборки; во время печати держится на 1.
    private func currentMaterialize(now: Date) -> Double {
        guard model.status == .transcribing else {
            return -1
        }
        guard let start = materializeStart else {
            return 1
        }
        return min(now.timeIntervalSince(start) / 1.0, 1)
    }

    /// -1 — не идёт; 0…1 — прогресс распада на пиксели.
    private func currentDissolve(now: Date) -> Double {
        guard let start = dissolveStart else {
            return -1
        }
        let p = now.timeIntervalSince(start) / 1.0
        return p > 1 ? -1 : max(0, p)
    }

    private func totalRotation(pendulum: Double, time: Double) -> Double {
        if motion.isFlying {
            var r = motion.tumbleAngle
            if motion.flightStyle == .glide {
                r += 4 * sin(time * 3.4)
            }
            return r
        }
        return pendulum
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
        if isDragging {
            return BuddyLayout.unitPoint(art: grabPart.anchor, in: panelSize)
        }
        // не в руке и не в полёте: выпрямляется вокруг точки опоры (ступней),
        // а не вокруг «гвоздя» в центре тела
        return BuddyLayout.unitPoint(art: CGPoint(x: 55, y: 134.6), in: panelSize)
    }

    /// Определяем, за что схватили (арт-координаты фронтального спрайта).
    private func hitTest(_ point: CGPoint) -> BuddyGrabPart {
        let (s, offset) = BuddyLayout.transform(for: panelSize)
        let art = CGPoint(x: (point.x - offset.x) / s, y: (point.y - offset.y) / s)

        if art.y < 46 {
            return .hair
        }
        if CGRect(x: 40, y: 46, width: 30, height: 12).contains(art) {
            return .phones
        }
        if art.y > 112 {
            return art.x < 55 ? .ankleL : .ankleR
        }
        // кисти в карманах: боковые зоны на бёдрах тянут за руку
        if CGRect(x: 25, y: 90, width: 15, height: 20).contains(art) {
            return .handL
        }
        if CGRect(x: 70, y: 90, width: 15, height: 20).contains(art) {
            return .handR
        }
        if CGRect(x: 34, y: 82, width: 42, height: 9).contains(art) {
            return art.x < 55 ? .hemL : .hemR
        }
        return .body
    }
}

private struct BuddyHitShape: Shape {
    func path(in rect: CGRect) -> Path {
        let (s, o) = BuddyLayout.transform(for: rect.size)
        let art = BuddySprites.frontArtRect
        return Path(
            CGRect(
                x: o.x + art.minX * s,
                y: o.y + art.minY * s,
                width: art.width * s,
                height: art.height * s
            )
        )
    }
}

// MARK: - Отрисовка спрайта с трансформом

private func drawSprite(
    _ ctx: GraphicsContext,
    _ sprite: BuddySprite,
    rect: CGRect,
    mirrored: Bool = false,
    preRotation: Double = 0,
    pivot: CGPoint? = nil,
    opacity: Double = 1
) {
    var local = ctx
    local.opacity = opacity
    if preRotation != 0, let pivot {
        local.translateBy(x: pivot.x, y: pivot.y)
        local.rotate(by: .degrees(preRotation))
        local.translateBy(x: -pivot.x, y: -pivot.y)
    }
    if mirrored {
        local.translateBy(x: rect.midX, y: 0)
        local.scaleBy(x: -1, y: 1)
        local.translateBy(x: -rect.midX, y: 0)
    }
    local.draw(sprite.image, in: rect)
}

// MARK: - Тело: выбор кадра по состоянию

private struct BuddySpriteBodyView: View {
    let status: DictationStatus
    let tick: Int
    let time: Double
    let grabbed: BuddyGrabPart?
    let motion: PetMotion
    let matPhase: Double
    let disPhase: Double
    let pendulum: Double
    let recElapsed: Double
    let amp: Double

    var body: some View {
        Canvas { context, size in
            var ctx = context
            applyArtTransform(&ctx, size: size)
            render(ctx)
        }
    }

    private func render(_ ctx: GraphicsContext) {
        let seq = motion.activeSeq
        let seqElapsed = time - motion.seqStart

        // Полёт: покадровые дуги E1/E6, затем позы с листа C
        switch motion.flightStyle {
        case .ballistic:
            // бросок: стойка → кульбит → горизонтальный полёт (E1)
            if seq == "e1" {
                if drawSeqCentered(
                    ctx, BuddySprites.frames(.throwArc),
                    base: 3, last: 15, fps: 14, elapsed: seqElapsed,
                    mirrored: motion.flightDirX < 0
                ) {
                    return
                }
                motion.clearSeq()
            }
            // толчок от стены: хвост дуги E6 доигрывается в полёте
            if seq == "e6" {
                if drawSeqCentered(
                    ctx, BuddySprites.frames(.wall),
                    base: 3, last: 15, fps: 14, elapsed: seqElapsed,
                    mirrored: motion.clingNormalX > 0
                ) {
                    return
                }
                motion.clearSeq()
            }
            // каждая фаза отскока — своя поза: полёт → клубок → распластался
            let kind: BuddySpriteKind
            let mirrored: Bool
            switch motion.bounceCount {
            case 0:
                kind = abs(motion.flightSpin) > 300 ? .tumble : .fly
                mirrored = flyMirrored(kind)
            case 1:
                kind = .tumble
                mirrored = false
            default:
                kind = .impact
                mirrored = motion.flightDirX > 0
            }
            drawCentered(ctx, kind, mirrored: mirrored)
            return
        case .glide:
            drawCentered(ctx, .glide, mirrored: motion.flightDirX < 0)
            return
        case .cling:
            // удар о стену и цепляние (E6, кадры до толчка)
            if seq == "e6" {
                let clamped = min(seqElapsed, (12.0 - 3.0) / 14.0)
                if drawSeqCentered(
                    ctx, BuddySprites.frames(.wall),
                    base: 3, last: 12, fps: 14, elapsed: clamped,
                    mirrored: motion.clingNormalX > 0
                ) {
                    return
                }
            }
            drawCentered(ctx, .cling, mirrored: motion.clingNormalX < 0)
            return
        case .none:
            break
        }

        // Вис за руку/ногу: сначала переходная дуга E5, потом поза с листа C
        if let grabbed, let hang = grabbed.hangSprite {
            if seq == "e5a" || seq == "e5l" {
                let frames = BuddySprites.frames(.grab)
                let base = seq == "e5a" ? 6 : 18
                let last = seq == "e5a" ? 11 : 23
                let f = Double(base) + seqElapsed * 16
                let idx = Int(f)
                if idx <= last && idx < frames.count {
                    // кадры сами показывают опрокидывание — глушим внешний
                    // поворот маятника, пока дуга не доиграна
                    drawHangFrame(ctx, frames[idx], anchor: grabbed.anchor, mirrored: hang.mirrored, preRotation: -pendulum)
                    if idx + 1 <= last && idx + 1 < frames.count {
                        drawHangFrame(ctx, frames[idx + 1], anchor: grabbed.anchor, mirrored: hang.mirrored, preRotation: -pendulum, opacity: f - Double(idx))
                    }
                    return
                }
                motion.clearSeq()
            }
            if let sprite = BuddySprites.sprite(hang.kind), let hp = sprite.hangPoint {
                let anchor = grabbed.anchor
                let hangX = hang.mirrored ? sprite.artSize.width - hp.x : hp.x
                let rect = CGRect(
                    x: anchor.x - hangX,
                    y: anchor.y - hp.y,
                    width: sprite.artSize.width,
                    height: sprite.artSize.height
                )
                // поза уже нарисована висящей: гасим угол равновесия,
                // остаётся только живое отклонение маятника
                drawSprite(
                    ctx, sprite, rect: rect,
                    mirrored: hang.mirrored,
                    preRotation: -grabbed.equilibrium,
                    pivot: anchor
                )
                return
            }
        }

        // отпустили без броска — дуга захвата больше не нужна
        if grabbed == nil, seq == "e5a" || seq == "e5l" {
            motion.clearSeq()
        }

        // Слушает: чашка наушника у уха (дуги E7), поверх — аура кодом
        if status == .recording && recElapsed >= 0 {
            if recElapsed < 1.0,
               drawSeqGrounded(
                   ctx, BuddySprites.frames(.listenIn),
                   base: 0, last: 11, fps: 12, elapsed: recElapsed
               ) {
                return
            }
            let loop = BuddySprites.frames(.listenLoop)
            if !loop.isEmpty {
                let ft = time * 10
                let k = Int(ft) % loop.count
                let next = (k + 1) % loop.count
                drawGroundedFrame(ctx, loop[k])
                drawGroundedFrame(ctx, loop[next], opacity: ft - ft.rounded(.down))
                return
            }
        }

        // Печать: вход/выход — дуги листа E3, удержание — цикл «печатает»
        if status == .transcribing && matPhase >= 0 {
            let frames = BuddySprites.frames(.typing)
            if matPhase < 1, drawSeqGrounded(
                ctx, frames, base: 0, last: 11, fps: 12,
                elapsed: matPhase, phaseDriven: true
            ) {
                return
            }
            // удержание печати: кадры «печатает» крутятся по кругу
            // (10 → 13 и снова с 10) — анимация постоянно перезапускается
            // с момента печати, как непрерывный набор текста
            if frames.count >= 13 {
                let loopIdx = [9, 10, 11, 12]
                let ft = time * 12
                let k = Int(ft) % loopIdx.count
                let next = (k + 1) % loopIdx.count
                drawGroundedFrame(ctx, frames[loopIdx[k]])
                drawGroundedFrame(ctx, frames[loopIdx[next]], opacity: ft - ft.rounded(.down))
                return
            }
        }
        if disPhase >= 0 && disPhase < 1 {
            let frames = BuddySprites.frames(.typing)
            if drawSeqGrounded(
                ctx, frames, base: 12, last: 23, fps: 12,
                elapsed: disPhase, phaseDriven: true
            ) {
                return
            }
        }

        // Приземление (E2) и «оглушён → стойка» (E4)
        if seq == "e7o" {
            if drawSeqGrounded(
                ctx, BuddySprites.frames(.listenOut),
                base: 0, last: 7, fps: 12, elapsed: seqElapsed
            ) {
                return
            }
            motion.clearSeq()
        }

        if seq == "e2" || seq == "e4" {
            let frames = seq == "e2"
                ? BuddySprites.frames(.landing)
                : BuddySprites.frames(.recover)
            let base = seq == "e2" ? 4 : 0
            if drawSeqGrounded(
                ctx, frames, base: base, last: frames.count - 1, fps: 13,
                elapsed: seqElapsed,
                mirrored: seq == "e2" && motion.flightDirX > 0
            ) {
                return
            }
            motion.clearSeq()
        }

        drawGrounded(ctx, .front)
    }

    private func drawGroundedFrame(
        _ ctx: GraphicsContext, _ frame: BuddySprite, mirrored: Bool = false, opacity: Double = 1
    ) {
        let rect = CGRect(
            x: 55 - frame.artSize.width / 2,
            y: 134.6 - frame.artSize.height,
            width: frame.artSize.width,
            height: frame.artSize.height
        )
        drawSprite(ctx, frame, rect: rect, mirrored: mirrored, opacity: opacity)
    }

    private func drawCenteredFrame(
        _ ctx: GraphicsContext, _ frame: BuddySprite, mirrored: Bool, opacity: Double = 1
    ) {
        let rect = CGRect(
            x: 55 - frame.artSize.width / 2,
            y: 66 - frame.artSize.height / 2,
            width: frame.artSize.width,
            height: frame.artSize.height
        )
        drawSprite(ctx, frame, rect: rect, mirrored: mirrored, opacity: opacity)
    }

    /// Кадр дуги виса: верхняя точка (кисть/щиколотка) у якоря захвата.
    private func drawHangFrame(
        _ ctx: GraphicsContext, _ frame: BuddySprite, anchor: CGPoint,
        mirrored: Bool, preRotation: Double, opacity: Double = 1
    ) {
        let rect = CGRect(
            x: anchor.x - frame.artSize.width / 2,
            y: anchor.y,
            width: frame.artSize.width,
            height: frame.artSize.height
        )
        var local = ctx
        local.opacity = opacity
        local.translateBy(x: anchor.x, y: anchor.y)
        local.rotate(by: .degrees(preRotation))
        local.translateBy(x: -anchor.x, y: -anchor.y)
        drawSprite(local, frame, rect: rect, mirrored: mirrored)
    }

    // MARK: Проигрывание дуг с межкадровым кроссфейдом:
    // рисуются текущий кадр и следующий с долевой прозрачностью — движение
    // читается плавным, полукадры дают лёгкое «смазывание».

    @discardableResult
    private func drawSeqGrounded(
        _ ctx: GraphicsContext, _ frames: [BuddySprite],
        base: Int, last: Int, fps: Double, elapsed: Double,
        mirrored: Bool = false, phaseDriven: Bool = false
    ) -> Bool {
        let f = Double(base) + elapsed * fps
        let i0 = Int(f)
        guard i0 <= last, i0 < frames.count, i0 >= 0 else {
            return false
        }
        drawGroundedFrame(ctx, frames[i0], mirrored: mirrored)
        let i1 = i0 + 1
        if i1 <= last && i1 < frames.count {
            drawGroundedFrame(ctx, frames[i1], mirrored: mirrored, opacity: f - Double(i0))
        }
        return true
    }

    @discardableResult
    private func drawSeqCentered(
        _ ctx: GraphicsContext, _ frames: [BuddySprite],
        base: Int, last: Int, fps: Double, elapsed: Double,
        mirrored: Bool
    ) -> Bool {
        let f = Double(base) + elapsed * fps
        let i0 = Int(f)
        guard i0 <= last, i0 < frames.count, i0 >= 0 else {
            return false
        }
        drawCenteredFrame(ctx, frames[i0], mirrored: mirrored)
        let i1 = i0 + 1
        if i1 <= last && i1 < frames.count {
            drawCenteredFrame(ctx, frames[i1], mirrored: mirrored, opacity: f - Double(i0))
        }
        return true
    }

    private func flyMirrored(_ kind: BuddySpriteKind) -> Bool {
        // fly нарисован летящим влево, tumble — нейтральный
        kind == .fly ? motion.flightDirX > 0 : false
    }

    private func drawGrounded(_ ctx: GraphicsContext, _ kind: BuddySpriteKind, opacity: Double = 1) {
        guard let sprite = BuddySprites.sprite(kind) else {
            return
        }
        let rect = CGRect(
            x: 55 - sprite.artSize.width / 2,
            y: 134.6 - sprite.artSize.height,
            width: sprite.artSize.width,
            height: sprite.artSize.height
        )
        drawSprite(ctx, sprite, rect: rect, opacity: opacity)
    }

    private func drawCentered(_ ctx: GraphicsContext, _ kind: BuddySpriteKind, mirrored: Bool) {
        guard let sprite = BuddySprites.sprite(kind) else {
            return
        }
        let rect = CGRect(
            x: 55 - sprite.artSize.width / 2,
            y: 66 - sprite.artSize.height / 2,
            width: sprite.artSize.width,
            height: sprite.artSize.height
        )
        drawSprite(ctx, sprite, rect: rect, mirrored: mirrored)
    }
}

// MARK: - Синяя аура записи (реагирует на реальный голос)

private struct BuddyAuraView: View {
    let amp: Double
    let time: Double

    var body: some View {
        Canvas { context, size in
            var ctx = context
            applyArtTransform(&ctx, size: size)
            guard let front = BuddySprites.sprite(.front) else {
                return
            }
            let rect = BuddySprites.frontArtRect
            let pulse = 0.5 + 0.5 * sin(time * 4.2)
            let power = 0.18 + 0.82 * (0.75 * amp + 0.25 * pulse * amp + 0.10 * pulse)

            // широкий ореол вокруг силуэта
            var outer = ctx
            outer.opacity = 0.60 * power
            outer.translateBy(x: 55, y: 70)
            outer.scaleBy(x: 1.10 + 0.06 * amp, y: 1.10 + 0.06 * amp)
            outer.translateBy(x: -55, y: -70)
            outer.drawLayer { layer in
                layer.addFilter(.colorMultiply(BuddyPalette.aura))
                layer.addFilter(.blur(radius: 11 + 7 * amp))
                layer.draw(front.image, in: rect)
            }

            // усиленное свечение вокруг головы
            var head = ctx
            head.opacity = 0.55 * power
            head.translateBy(x: 55, y: 30)
            head.scaleBy(x: 1.18 + 0.08 * amp, y: 1.18 + 0.08 * amp)
            head.translateBy(x: -55, y: -30)
            head.clipToLayer { layer in
                layer.fill(
                    Path(ellipseIn: CGRect(x: 24, y: -6, width: 62, height: 62)),
                    with: .color(.white)
                )
            }
            head.drawLayer { layer in
                layer.addFilter(.colorMultiply(BuddyPalette.aura))
                layer.addFilter(.blur(radius: 13 + 8 * amp))
                layer.draw(front.image, in: rect)
            }

            // глаза светятся в такт голосу
            var eyes = ctx
            eyes.opacity = 0.55 + 0.4 * amp
            eyes.drawLayer { layer in
                layer.addFilter(.blur(radius: 2.4))
                for c in [BuddyPalette.eyeL, BuddyPalette.eyeR] {
                    layer.fill(
                        Path(ellipseIn: CGRect(x: c.x - 3.4, y: c.y - 3.4, width: 6.8, height: 6.8)),
                        with: .color(BuddyPalette.eyeGlow)
                    )
                }
            }
        }
    }
}

// MARK: - Инвиз: призрачный силуэт + бегущий блик

private struct BuddyGlassView: View {
    let time: Double

    var body: some View {
        Canvas { context, size in
            var ctx = context
            applyArtTransform(&ctx, size: size)
            guard let front = BuddySprites.sprite(.front) else {
                return
            }
            let rect = BuddySprites.frontArtRect

            // еле заметный призрак фигуры
            var ghost = ctx
            ghost.opacity = 0.10
            ghost.draw(front.image, in: rect)

            // плавный диагональный блик по силуэту
            let pos = (time / 4.2).truncatingRemainder(dividingBy: 1.0)
            let stops: [Gradient.Stop] = [
                .init(color: .clear, location: max(0, pos - 0.16)),
                .init(color: BuddyPalette.sheen.opacity(0.30), location: pos),
                .init(color: .clear, location: min(1, pos + 0.16)),
            ]
            var sheen = ctx
            sheen.drawLayer { layer in
                layer.draw(front.image, in: rect)
                layer.blendMode = .sourceAtop
                layer.fill(
                    Path(rect),
                    with: .linearGradient(
                        Gradient(stops: stops),
                        startPoint: CGPoint(x: rect.minX, y: rect.minY),
                        endPoint: CGPoint(x: rect.maxX, y: rect.maxY)
                    )
                )
                layer.blendMode = .destinationIn
                layer.fill(Path(rect), with: .color(.white.opacity(0.55)))
            }
            _ = sheen
        }
    }
}

// MARK: - Эффекты: вспышка энергии, «z-z-z»

private struct BuddyEffectsView: View {
    let status: DictationStatus
    let tick: Int
    let time: Double
    let amp: Double
    let burstAge: Double
    let burstPoint: CGPoint

    var body: some View {
        Canvas { context, size in
            var ctx = context
            applyArtTransform(&ctx, size: size)

            // вспышка энергии: расходящееся кольцо
            if burstAge >= 0 && burstAge < 0.38 {
                let t = burstAge / 0.38
                let radius = 6 + 26 * t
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
                    with: .color(BuddyPalette.holoBright.opacity(alpha)),
                    style: StrokeStyle(lineWidth: 2.2 * (1 - t) + 0.6)
                )
            }

            if status == .unavailable && tick % 14 < 8 {
                drawZzz(&ctx)
            }
        }
    }

    private func drawZzz(_ ctx: inout GraphicsContext) {
        func zGlyph(at origin: CGPoint, size zs: CGFloat, alpha: Double) {
            var z = Path()
            z.move(to: origin)
            z.addLine(to: CGPoint(x: origin.x + zs, y: origin.y))
            z.addLine(to: CGPoint(x: origin.x, y: origin.y + zs))
            z.addLine(to: CGPoint(x: origin.x + zs, y: origin.y + zs))
            ctx.stroke(
                z,
                with: .color(Color.white.opacity(alpha)),
                style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round)
            )
        }
        zGlyph(at: CGPoint(x: 84, y: 18), size: 4, alpha: 0.5)
        zGlyph(at: CGPoint(x: 91, y: 9), size: 5.5, alpha: 0.75)
    }
}
