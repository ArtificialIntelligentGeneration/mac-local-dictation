import SwiftUI

// MARK: - Общая физика пэтов: маятник на точке захвата + полёт

enum FlightStyle {
    case none, ballistic, cling, glide
}

/// Параметры маятника для конкретной точки захвата.
/// Каждый пэт сам сопоставляет свои части тела этим параметрам.
struct PendulumSpec {
    var equilibrium: Double
    var frequency: Double
    var damping: Double
    var drive: Double
    /// Абсолютные пределы угла (для захвата за корпус); nil — «равновесие ±65°».
    var clamp: ClosedRange<Double>?
    /// Дёргается ли пэт рывками, сопротивляясь удержанию.
    var resists: Bool
    /// Свободное вращение: без мягкого предела ±65° — за эту точку
    /// пэта можно прокрутить полный оборот.
    var freeSpin: Bool = false
}

/// Маятник на точке захвата + состояние полёта.
@MainActor
final class PetMotion {
    private(set) var angle: Double = 0
    private var omega: Double = 0
    private var lastUpdate: TimeInterval = 0
    private var lastKick: TimeInterval = 0

    /// Сглаженная скорость мыши для драйва маятника (пишет контроллер).
    var dragVelocityX: Double = 0
    var dragVelocityY: Double = 0

    /// Полёт
    var flightStyle: FlightStyle = .none
    var tumbleAngle: Double = 0
    var squash: Double = 0
    /// Направление полёта по X (±1) — для зеркалирования спрайтовых поз.
    var flightDirX: Double = 1
    /// Текущая угловая скорость кувырка (для выбора позы: полёт/клубок).
    var flightSpin: Double = 0
    /// Сторона стены при цеплянии: нормаль по X (+1 — стена слева).
    var clingNormalX: Double = 1
    /// Сколько раз отскочил в текущем полёте — каждая поза отскока своя.
    var bounceCount = 0
    /// Момент приземления — короткая поза «оглушён» после жёсткой посадки.
    private(set) var landTime: TimeInterval = -10

    func markLanded() {
        landTime = Date().timeIntervalSinceReferenceDate
    }

    /// Активная покадровая последовательность (лист E) и момент её старта.
    /// Для e5 сторона (рука/нога, лево/право) хранится в суффиксе имени.
    private(set) var activeSeq: String?
    private(set) var seqStart: TimeInterval = 0

    func startSeq(_ name: String) {
        activeSeq = name
        seqStart = Date().timeIntervalSinceReferenceDate
        if name == "e2" || name == "e4" {
            // дуга приземления сама содержит выпрямление —
            // внешний наклон обнуляем, иначе «заваливается горизонт»
            angle = 0
            omega = 0
        }
    }

    func clearSeq() {
        activeSeq = nil
    }

    var isFlying: Bool {
        flightStyle != .none
    }

    /// Живой уровень микрофона (0…1), пишет контроллер из AudioLevelMonitor.
    var micLevel: Double = 0

    /// Вспышка энергии при отталкивании/приземлении (арт-координаты).
    private(set) var burstTime: TimeInterval = 0
    private(set) var burstPoint: CGPoint = .zero

    func chakraBurst(at point: CGPoint) {
        burstPoint = point
        burstTime = Date().timeIntervalSinceReferenceDate
    }

    var onCloakChange: ((Bool) -> Void)?
    private(set) var isCloaked = false

    func setCloaked(_ value: Bool) {
        guard value != isCloaked else {
            return
        }
        isCloaked = value
        onCloakChange?(value)
    }

    func recoverFromTumble() {
        var residual = tumbleAngle.truncatingRemainder(dividingBy: 360)
        if residual > 180 {
            residual -= 360
        }
        if residual < -180 {
            residual += 360
        }
        angle = min(max(residual, -110), 110)
        omega = 0
        tumbleAngle = 0
        flightStyle = .none
    }

    func step(now: TimeInterval, spec: PendulumSpec?) -> Double {
        if lastUpdate == 0 || now - lastUpdate > 0.5 {
            lastUpdate = now
        }
        let dt = min(max(now - lastUpdate, 0), 1.0 / 30.0)
        lastUpdate = now
        guard dt > 0 else {
            return angle
        }

        squash *= exp(-dt * 5)

        let eq = spec?.equilibrium ?? 0
        let freq = spec?.frequency ?? 5.5
        // без захвата гасим колебания почти критически: отпущенный/приземлившийся
        // пэт коротко доворачивается в стойку, а не раскачивается «на гвозде»
        let damp = spec?.damping ?? 4.6
        let drive = spec?.drive ?? 0

        if spec == nil {
            // нормализуем после «солнышка», чтобы возвращался по короткой дуге
            angle = angle.truncatingRemainder(dividingBy: 360)
            if angle > 180 {
                angle -= 360
            }
            if angle < -180 {
                angle += 360
            }
        }

        // Накачка от движения мыши: горизонтальная скорость качает у равновесия,
        // вертикальная — на боковых участках дуги. Круговое движение курсора
        // раскручивает пэта «солнышком» в обе стороны. Множитель делает отклик
        // на движения руки доминирующим над собственными колебаниями.
        let rad = shortestDelta(from: eq) * .pi / 180
        let pump = 6.0 * drive * (dragVelocityX * cos(rad) + dragVelocityY * sin(rad))
        // гравитация маятника через синус: в верхней точке сила исчезает,
        // поэтому раскрученного пэта можно провернуть на полный оборот
        let spring = (freq * freq) * sin(rad) * 180 / .pi
        omega += (-spring - 2 * damp * omega - pump) * dt

        // сопротивление рывками — только когда пользователь держит его неподвижно
        let userActive = abs(dragVelocityX) + abs(dragVelocityY) > 120
        if let spec, spec.resists, !userActive, abs(omega) < 200, now - lastKick > 0.65 {
            lastKick = now
            omega += angle >= eq ? -85 : 85
        }

        omega = min(max(omega, -1300), 1300)
        angle += omega * dt

        // мягкий предел ±65° от равновесия — если не раскрутили до «солнышка»;
        // точки со свободным вращением предела не имеют
        if abs(omega) < 200, let spec, !spec.freeSpin {
            if let clamp = spec.clamp {
                angle = min(max(angle, clamp.lowerBound), clamp.upperBound)
            } else {
                angle = min(max(angle, eq - 65), eq + 65)
            }
        }

        if spec == nil {
            let decay = exp(-dt * 6)
            dragVelocityX *= decay
            dragVelocityY *= decay
        }
        return angle
    }

    private func shortestDelta(from eq: Double) -> Double {
        var d = (angle - eq).truncatingRemainder(dividingBy: 360)
        if d > 180 {
            d -= 360
        }
        if d < -180 {
            d += 360
        }
        return d
    }
}
