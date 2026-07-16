import AppKit
import Combine
import SwiftUI

@MainActor
final class FloatingPanelController {
    private let panel: FloatingPanel
    private let model: DictationController
    private let motion = PetMotion()
    private let frostedView = NSVisualEffectView()
    private let audioMonitor = AudioLevelMonitor()
    private var cancellables = Set<AnyCancellable>()

    private var dragStartOrigin: NSPoint?
    private var dragStartMouse: NSPoint?
    private var lastDragMouse: NSPoint?
    private var lastDragTime: TimeInterval?

    // Свежая скорость для броска (без затухания маятника)
    private var flickVX: Double = 0
    private var flickVY: Double = 0

    // Полёт
    private enum FlightPhase {
        case ballistic
        case clinging(until: TimeInterval, normal: CGVector, lean: Double)
        case gliding
    }

    private var flightTimer: Timer?
    private var flightPhase: FlightPhase = .ballistic
    private var flightVelocity = CGVector.zero
    private var tumbleOmega: Double = 0
    private var wallJumps = 0
    /// Были ли удары о стены/пол в этом полёте — жёсткая посадка → «оглушён».
    private var hadImpact = false
    private var micTimer: Timer?

    private let positionXKey = "floatingButtonOriginX"
    private let positionYKey = "floatingButtonOriginY"

    init(model: DictationController) {
        self.model = model
        let panelSize = Self.panelSize(for: model.petKind)
        panel = FloatingPanel(
            contentRect: NSRect(origin: .zero, size: panelSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false

        let view = FloatingPetView(
            model: model,
            motion: motion,
            onDragChanged: { [weak self] translation in
                self?.dragPanel(by: translation)
            },
            onDragEnded: { [weak self] in
                self?.finishDragging()
            }
        )

        let container = NSView(frame: NSRect(origin: .zero, size: panelSize))
        container.wantsLayer = true
        container.layer?.backgroundColor = NSColor.clear.cgColor

        // «Стекло» инвиза: лёгкое системное размытие фона по силуэту,
        // полупрозрачное — текст за пэтом остаётся читаемым.
        frostedView.frame = container.bounds
        frostedView.autoresizingMask = [.width, .height]
        frostedView.blendingMode = .behindWindow
        frostedView.material = .hudWindow
        frostedView.state = .active
        frostedView.maskImage = Self.silhouetteMask(kind: model.petKind, size: panelSize)
        frostedView.alphaValue = 0
        container.addSubview(frostedView)

        let hostingView = NSHostingView(rootView: view)
        hostingView.frame = container.bounds
        hostingView.autoresizingMask = [.width, .height]
        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = NSColor.clear.cgColor
        container.addSubview(hostingView)

        panel.contentView = container

        motion.onCloakChange = { [weak self] cloaked in
            guard let self else {
                return
            }
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.35
                // полупрозрачное стекло: сквозь него видно текст
                self.frostedView.animator().alphaValue = cloaked ? 0.55 : 0
            }
        }

        restorePosition()

        model.$isOverlayVisible
            .removeDuplicates()
            .sink { [weak self] isVisible in
                guard let self else {
                    return
                }
                if isVisible {
                    self.panel.orderFrontRegardless()
                } else {
                    self.panel.orderOut(nil)
                }
            }
            .store(in: &cancellables)

        // Смена пэта в настройках: панель меняет размер и маску инвиза
        model.$petKind
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] kind in
                self?.applyPetKind(kind)
            }
            .store(in: &cancellables)

        // Реальный уровень микрофона — только пока идёт запись
        model.$status
            .map { $0 == .recording }
            .removeDuplicates()
            .sink { [weak self] recording in
                guard let self else {
                    return
                }
                if recording {
                    self.audioMonitor.start()
                    self.startMicPolling()
                } else {
                    self.audioMonitor.stop()
                    self.stopMicPolling()
                    self.motion.micLevel = 0
                }
            }
            .store(in: &cancellables)
    }

    func savePosition() {
        let origin = panel.frame.origin
        UserDefaults.standard.set(origin.x, forKey: positionXKey)
        UserDefaults.standard.set(origin.y, forKey: positionYKey)
    }

    // MARK: - Микрофон → физика

    private func startMicPolling() {
        micTimer?.invalidate()
        micTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else {
                    return
                }
                self.motion.micLevel = self.audioMonitor.level
            }
        }
    }

    private func stopMicPolling() {
        micTimer?.invalidate()
        micTimer = nil
    }

    // MARK: - Перетаскивание

    private func dragPanel(by translation: CGSize) {
        if motion.isFlying {
            motion.clearSeq()
        }
        stopFlight(recover: true)

        if dragStartOrigin == nil {
            dragStartOrigin = panel.frame.origin
            dragStartMouse = NSEvent.mouseLocation
            flickVX = 0
            flickVY = 0
        }

        guard let start = dragStartOrigin, let startMouse = dragStartMouse else {
            return
        }

        let mouse = NSEvent.mouseLocation

        let now = Date().timeIntervalSinceReferenceDate
        if let lastMouse = lastDragMouse, let lastTime = lastDragTime, now > lastTime {
            let dt = min(now - lastTime, 0.1)
            if dt > 0.001 {
                let vx = Double(mouse.x - lastMouse.x) / dt
                let vy = Double(mouse.y - lastMouse.y) / dt
                // маятник — плавная скорость, бросок — свежая
                motion.dragVelocityX = motion.dragVelocityX * 0.6 + vx * 0.4
                motion.dragVelocityY = motion.dragVelocityY * 0.6 + vy * 0.4
                flickVX = flickVX * 0.45 + vx * 0.55
                flickVY = flickVY * 0.45 + vy * 0.55
            }
        }
        lastDragMouse = mouse
        lastDragTime = now

        var origin = NSPoint(
            x: start.x + (mouse.x - startMouse.x),
            y: start.y + (mouse.y - startMouse.y)
        )

        if let screen = screen(containing: origin) ?? panel.screen ?? NSScreen.main {
            let visible = screen.visibleFrame
            let inset = contentInset
            origin.x = min(
                max(origin.x, visible.minX - inset.width),
                visible.maxX - panel.frame.width + inset.width
            )
            origin.y = min(
                max(origin.y, visible.minY - inset.height),
                visible.maxY - panel.frame.height + inset.height
            )
        }

        panel.setFrameOrigin(origin)
    }

    /// Отступ от края панели до края арта: панель больше рисунка,
    /// чтобы вращение не обрезалось, но к краю экрана прижимается сам арт.
    private var contentInset: NSSize {
        switch model.petKind {
        case .knight:
            NSSize(
                width: (KnightLayout.panelW - KnightArt.viewW * KnightLayout.artScaleValue) / 2,
                height: (KnightLayout.panelH - KnightArt.viewH * KnightLayout.artScaleValue) / 2
            )
        case .buddy:
            NSSize(
                width: (BuddyLayout.panelW - BuddyArt.viewW * BuddyLayout.artScaleValue) / 2,
                height: (BuddyLayout.panelH - BuddyArt.viewH * BuddyLayout.artScaleValue) / 2
            )
        }
    }

    private func finishDragging() {
        // если перед отпусканием мышь стояла — это не бросок
        let lastMove = lastDragTime ?? 0
        let stale = Date().timeIntervalSinceReferenceDate - lastMove > 0.09

        dragStartOrigin = nil
        dragStartMouse = nil
        lastDragMouse = nil
        lastDragTime = nil

        let speed = hypot(flickVX, flickVY)
        if !stale && speed > 240 {
            startFlight(vx: flickVX, vy: flickVY)
        } else {
            savePosition()
        }
        flickVX = 0
        flickVY = 0
    }

    // MARK: - Полёт ниндзя

    private func startFlight(vx: Double, vy: Double) {
        stopFlight(recover: false)
        flightVelocity = CGVector(dx: vx, dy: vy)
        tumbleOmega = min(max(vx * 0.30, -680), 680)
        motion.flightStyle = .ballistic
        motion.tumbleAngle = 0
        motion.flightDirX = vx >= 0 ? 1 : -1
        motion.flightSpin = tumbleOmega
        motion.startSeq("e1")
        flightPhase = .ballistic
        wallJumps = 0
        hadImpact = false
        motion.bounceCount = 0

        flightTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 120.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.flightStep(dt: 1.0 / 120.0)
            }
        }
    }

    private func flightStep(dt: Double) {
        var origin = panel.frame.origin
        let screenRef = screen(containing: origin) ?? panel.screen ?? NSScreen.main
        guard let visible = screenRef?.visibleFrame else {
            stopFlight(recover: true)
            savePosition()
            return
        }
        let now = Date().timeIntervalSinceReferenceDate
        let inset = contentInset
        let minX = visible.minX - inset.width
        let maxX = visible.maxX - panel.frame.width + inset.width
        let minY = visible.minY - inset.height
        let maxY = visible.maxY - panel.frame.height + inset.height

        switch flightPhase {
        case .clinging(let until, let normal, let lean):
            // висит на стене на «чакре»: плавно доворачивается в позу
            motion.tumbleAngle += (lean - motion.tumbleAngle) * min(1, dt * 14)
            if now >= until {
                // отталкивается со вспышкой чакры
                wallJumps += 1
                let contact = clingContactPoint(normal: normal)
                motion.chakraBurst(at: contact)

                if wallJumps >= 2 {
                    flightPhase = .gliding
                    motion.flightStyle = .glide
                    flightVelocity = CGVector(dx: Double(normal.dx) * 220, dy: -40)
                    motion.flightDirX = Double(normal.dx) >= 0 ? 1 : -1
                    motion.clearSeq()
                } else {
                    flightPhase = .ballistic
                    motion.flightStyle = .ballistic
                    flightVelocity = CGVector(
                        dx: Double(normal.dx) * 640,
                        dy: normal.dy < 0 ? -460 : 400
                    )
                    tumbleOmega = Double(normal.dx) * 240
                    motion.flightDirX = Double(normal.dx) >= 0 ? 1 : -1
                    motion.flightSpin = tumbleOmega
                }
            }
            return

        case .gliding:
            // плавный спуск, выравнивается
            flightVelocity.dy = max(flightVelocity.dy - 900 * dt, -240)
            flightVelocity.dx *= exp(-dt * 2.2)
            motion.tumbleAngle *= exp(-dt * 6)

            origin.x += flightVelocity.dx * dt
            origin.y += flightVelocity.dy * dt
            origin.x = min(max(origin.x, minX), maxX)

            if origin.y <= minY {
                origin.y = minY
                panel.setFrameOrigin(origin)
                motion.tumbleAngle = 0
                motion.chakraBurst(at: landingBurstPoint)
                motion.markLanded()
                motion.startSeq("e2")
                stopFlight(recover: true)
                savePosition()
                return
            }
            panel.setFrameOrigin(origin)
            return

        case .ballistic:
            break
        }

        // баллистика
        flightVelocity.dy -= 2600 * dt
        flightVelocity.dx *= exp(-dt * 0.4)
        origin.x += flightVelocity.dx * dt
        origin.y += flightVelocity.dy * dt
        motion.tumbleAngle += tumbleOmega * dt
        motion.flightSpin = tumbleOmega
        if abs(flightVelocity.dx) > 40 {
            motion.flightDirX = flightVelocity.dx >= 0 ? 1 : -1
        }

        let speed = hypot(flightVelocity.dx, flightVelocity.dy)

        func tryCling(normal: CGVector) -> Bool {
            // цепляется только за вертикальные стены; поза уже нарисована
            // в кадрах листа E6 — дополнительный наклон не нужен,
            // иначе «заваливается горизонт»
            guard normal.dy == 0, speed < 2700, wallJumps < 3 else {
                return false
            }
            let lean = 0.0
            // цепляние длится дольше кадра: проигрывается дуга листа E6
            flightPhase = .clinging(until: now + 0.55, normal: normal, lean: lean)
            motion.flightStyle = .cling
            motion.clingNormalX = Double(normal.dx)
            motion.startSeq("e6")
            flightVelocity = .zero
            tumbleOmega = 0
            motion.chakraBurst(at: clingContactPoint(normal: normal))
            return true
        }

        // левая стена
        if origin.x < minX {
            origin.x = minX
            if !tryCling(normal: CGVector(dx: 1, dy: 0)) {
                flightVelocity.dx = -flightVelocity.dx * 0.45
                tumbleOmega *= 0.6
                motion.squash = 1
                hadImpact = true
            }
        }
        // правая стена
        if origin.x > maxX {
            origin.x = maxX
            if !tryCling(normal: CGVector(dx: -1, dy: 0)) {
                flightVelocity.dx = -flightVelocity.dx * 0.45
                tumbleOmega *= 0.6
                motion.squash = 1
                hadImpact = true
            }
        }
        // потолок
        if origin.y > maxY {
            origin.y = maxY
            if !tryCling(normal: CGVector(dx: 0, dy: -1)) {
                flightVelocity.dy = -abs(flightVelocity.dy) * 0.35
                motion.squash = 1
                hadImpact = true
            }
        }
        // пол
        if origin.y < minY {
            origin.y = minY
            if abs(flightVelocity.dy) > 320 {
                hadImpact = true
                motion.bounceCount += 1
                motion.clearSeq()
                flightVelocity.dy = abs(flightVelocity.dy) * 0.36
                flightVelocity.dx *= 0.72
                tumbleOmega *= 0.55
                if abs(flightVelocity.dy) > 500 {
                    motion.squash = 0.8
                }
            } else {
                // приземлился: вспышка у ног; после жёсткого полёта — «оглушён»
                panel.setFrameOrigin(origin)
                motion.chakraBurst(at: landingBurstPoint)
                motion.markLanded()
                motion.recoverFromTumble()
                motion.startSeq(hadImpact ? "e4" : "e2")
                stopFlight(recover: false)
                savePosition()
                return
            }
        }

        panel.setFrameOrigin(origin)
    }

    /// Точка контакта со стеной в арт-координатах (для вспышки энергии).
    private func clingContactPoint(normal: CGVector) -> CGPoint {
        switch model.petKind {
        case .knight:
            if normal.dy < 0 {
                return CGPoint(x: 50, y: 4)
            }
            return normal.dx > 0 ? CGPoint(x: 6, y: 66) : CGPoint(x: 94, y: 66)
        case .buddy:
            if normal.dy < 0 {
                return CGPoint(x: 55, y: 3)
            }
            return normal.dx > 0 ? CGPoint(x: 29, y: 75) : CGPoint(x: 81, y: 75)
        }
    }

    private func stopFlight(recover: Bool) {
        flightTimer?.invalidate()
        flightTimer = nil
        if recover, motion.isFlying {
            motion.recoverFromTumble()
        }
    }

    // MARK: - Пэт-специфика: размер панели, маска силуэта, точки вспышек

    private static func panelSize(for kind: PetKind) -> NSSize {
        switch kind {
        case .knight:
            NSSize(width: KnightLayout.panelW, height: KnightLayout.panelH)
        case .buddy:
            NSSize(width: BuddyLayout.panelW, height: BuddyLayout.panelH)
        }
    }

    private static func silhouetteMask(kind: PetKind, size: CGSize) -> NSImage {
        NSImage(size: size, flipped: true) { _ in
            guard let cg = NSGraphicsContext.current?.cgContext else {
                return false
            }
            cg.setFillColor(NSColor.white.cgColor)
            switch kind {
            case .knight:
                let (s, offset) = KnightLayout.transform(for: size)
                cg.translateBy(x: offset.x, y: offset.y)
                cg.scaleBy(x: s, y: s)
                for piece in KnightArt.pieces where piece.glassVisible {
                    cg.addPath(piece.path.cgPath)
                    cg.fillPath()
                }
            case .buddy:
                // маска — альфа фронтального спрайта с листа B
                guard let front = BuddySprites.sprite(.front) else {
                    return false
                }
                let (s, offset) = BuddyLayout.transform(for: size)
                let art = BuddySprites.frontArtRect
                let dest = CGRect(
                    x: offset.x + art.minX * s,
                    y: offset.y + art.minY * s,
                    width: art.width * s,
                    height: art.height * s
                )
                front.nsImage.draw(
                    in: dest,
                    from: .zero,
                    operation: .sourceOver,
                    fraction: 1,
                    respectFlipped: true,
                    hints: nil
                )
            }
            return true
        }
    }

    /// Смена пэта в настройках: новый размер панели и маска инвиза.
    private func applyPetKind(_ kind: PetKind) {
        stopFlight(recover: true)

        let newSize = Self.panelSize(for: kind)
        var frame = panel.frame
        // держим нижний центр на месте, чтобы пэт «не прыгал» по экрану
        frame.origin.x += (frame.width - newSize.width) / 2
        frame.size = newSize

        if let visible = (screen(containing: frame.origin) ?? panel.screen ?? NSScreen.main)?.visibleFrame {
            frame.origin.x = min(max(frame.origin.x, visible.minX), visible.maxX - newSize.width)
            frame.origin.y = min(max(frame.origin.y, visible.minY), visible.maxY - newSize.height)
        }

        panel.setFrame(frame, display: true)
        frostedView.maskImage = Self.silhouetteMask(kind: kind, size: newSize)
        savePosition()
    }

    /// Точка у ног в арт-координатах — вспышка при приземлении.
    private var landingBurstPoint: CGPoint {
        switch model.petKind {
        case .knight:
            CGPoint(x: 44, y: 105)
        case .buddy:
            CGPoint(x: 55, y: 132)
        }
    }

    // MARK: - Позиция

    private func restorePosition() {
        let defaults = UserDefaults.standard

        if
            defaults.object(forKey: positionXKey) != nil,
            defaults.object(forKey: positionYKey) != nil
        {
            let origin = NSPoint(
                x: defaults.double(forKey: positionXKey),
                y: defaults.double(forKey: positionYKey)
            )

            if let screen = screen(containing: origin) {
                let visible = screen.visibleFrame
                let clamped = NSPoint(
                    x: min(max(origin.x, visible.minX), visible.maxX - panel.frame.width),
                    y: min(max(origin.y, visible.minY), visible.maxY - panel.frame.height)
                )
                panel.setFrameOrigin(clamped)
                return
            }
        }

        guard let visible = NSScreen.main?.visibleFrame else {
            return
        }

        panel.setFrameOrigin(
            NSPoint(
                x: visible.maxX - panel.frame.width - 28,
                y: visible.minY + 92
            )
        )
    }

    private func screen(containing origin: NSPoint) -> NSScreen? {
        NSScreen.screens.first { screen in
            screen.visibleFrame.contains(origin)
        }
    }
}

private final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool {
        false
    }

    override var canBecomeMain: Bool {
        false
    }
}
