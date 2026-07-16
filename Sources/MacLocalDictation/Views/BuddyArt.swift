import SwiftUI

// Портировано 1:1 из design/pet-concepts/2026-07-14/buddy-art.js —
// чиби-парень по листу B-character-turnaround: плотная шапка кудрей-колечек,
// наушники с большими чашками у челюсти, топографическая футболка,
// трёхтоновый камуфляж и массивные кроссовки. ViewBox 110×140.
enum BuddyArt {
    static let viewW: CGFloat = 110
    static let viewH: CGFloat = 140

    struct HairCircle {
        let x: Double
        let y: Double
        let r: Double
    }

    struct Piece {
        let name: String
        let path: Path
        let base: Color
        let top: Color
        let outlined: Bool
        let glassVisible: Bool
        /// Колечки кудрей: спираль + блик на каждом.
        let hairCircles: [HairCircle]?
        let hairSeed: Int
        /// Деталь «только штрих»: цвет = base.
        let strokeOnly: Bool
        let lineWidth: Double
        let opacity: Double
        let dash: [CGFloat]
        /// Имя куска, по которому клипается отрисовка (torso/shorts/pocketL/pocketR).
        let clip: String?

        init(
            name: String,
            path: Path,
            base: Color,
            top: Color,
            outlined: Bool,
            glassVisible: Bool,
            hairCircles: [HairCircle]? = nil,
            hairSeed: Int = 0,
            strokeOnly: Bool = false,
            lineWidth: Double = 1.0,
            opacity: Double = 1.0,
            dash: [CGFloat] = [],
            clip: String? = nil
        ) {
            self.name = name
            self.path = path
            self.base = base
            self.top = top
            self.outlined = outlined
            self.glassVisible = glassVisible
            self.hairCircles = hairCircles
            self.hairSeed = hairSeed
            self.strokeOnly = strokeOnly
            self.lineWidth = lineWidth
            self.opacity = opacity
            self.dash = dash
            self.clip = clip
        }
    }

    // MARK: - Палитра (цвета сэмплированы с листа B)

    private static func hex(_ v: UInt32, _ alpha: Double = 1) -> Color {
        Color(
            red: Double((v >> 16) & 0xFF) / 255,
            green: Double((v >> 8) & 0xFF) / 255,
            blue: Double(v & 0xFF) / 255
        ).opacity(alpha)
    }

    private static let hairTop = hex(0xCFA568)
    private static let hairBase = hex(0xA67C44)
    static let hairDark = hex(0x6B4A26)
    static let hairHi = hex(0xE8C98F)
    private static let skinTop = hex(0xF4D3A4)
    private static let skinBase = hex(0xE6B988)
    private static let shirtTop = hex(0xF6F4ED)
    private static let shirtBase = hex(0xDEDACD)
    private static let shirtShade = hex(0xD8D3C4)
    private static let phonesTop = hex(0x3A4048)
    private static let phonesBase = hex(0x101317)
    private static let phonesRing = hex(0x4A525C)
    private static let phonesHi = hex(0x6F7885)
    private static let shortsTop = hex(0x8A855F)
    private static let shortsBase = hex(0x6D6947)
    private static let camoDarkColor = hex(0x4B4F33)
    private static let camoBrownColor = hex(0x7A7050)
    private static let camoLightColor = hex(0xB3A87E)
    private static let shoeTop = hex(0x33383F)
    private static let shoeBase = hex(0x101318)
    private static let soleTop = hex(0x3C414A)
    private static let soleBase = hex(0x1C1F24)
    private static let soleHi = hex(0x9AA0A8)
    private static let laceColor = hex(0x4A515C)
    private static let teethTop = Color.white
    private static let teethBase = hex(0xE6EAF0)
    private static let mouthTop = hex(0x7A3D33)
    private static let mouthBase = hex(0x5B271F)
    private static let browColor = hex(0x5D4023)
    private static let topoColor = hex(0x2B2B2B)
    private static let stubbleColor = hex(0xA97F4E)
    private static let freckleColor = hex(0xD0A26E)
    private static let noseColor = hex(0xC08A5A)
    private static let pleatColor = hex(0x3F4430)
    static let ink = hex(0x14100B)

    // MARK: - Хелперы-генераторы (те же, что в buddy-art.js)

    private static func pt(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: x, y: y)
    }

    private static func circles(_ list: [HairCircle]) -> Path {
        var p = Path()
        for c in list {
            p.addEllipse(in: CGRect(x: c.x - c.r, y: c.y - c.r, width: 2 * c.r, height: 2 * c.r))
        }
        return p
    }

    private static func circles(_ list: [(Double, Double, Double)]) -> Path {
        circles(list.map { HairCircle(x: $0.0, y: $0.1, r: $0.2) })
    }

    static func arcPath(cx: Double, cy: Double, r: Double, a0deg: Double, sweepdeg: Double) -> Path {
        var p = Path()
        let a0 = a0deg * .pi / 180
        p.move(to: CGPoint(x: cx + r * cos(a0), y: cy + r * sin(a0)))
        p.addArc(
            center: CGPoint(x: cx, y: cy),
            radius: r,
            startAngle: .degrees(a0deg),
            endAngle: .degrees(a0deg + sweepdeg),
            clockwise: sweepdeg < 0
        )
        return p
    }

    /// Спираль колечка-кудряшки: от центра наружу, ~1.7 оборота.
    static func spiralPath(cx: Double, cy: Double, r: Double, phaseDeg: Double) -> Path {
        var p = Path()
        let n = 20
        let turns = 1.7
        for i in 0...n {
            let t = Double(i) / Double(n)
            let a = phaseDeg * .pi / 180 + t * turns * 2 * .pi
            let rad = r * (0.12 + 0.60 * t)
            let point = CGPoint(x: cx + rad * cos(a), y: cy + rad * sin(a))
            if i == 0 {
                p.move(to: point)
            } else {
                p.addLine(to: point)
            }
        }
        return p
    }

    /// Эллипс с наклоном (полигон из 36 точек — на этом масштабе гладко).
    private static func rotEllipse(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, _ deg: Double) -> Path {
        var p = Path()
        let a = deg * .pi / 180
        let n = 36
        for i in 0..<n {
            let t = Double(i) / Double(n) * 2 * .pi
            let ex = rx * cos(t), ey = ry * sin(t)
            let point = CGPoint(
                x: cx + ex * cos(a) - ey * sin(a),
                y: cy + ex * sin(a) + ey * cos(a)
            )
            if i == 0 {
                p.move(to: point)
            } else {
                p.addLine(to: point)
            }
        }
        p.closeSubpath()
        return p
    }

    /// Кольцо кудрей вокруг центра головы.
    private static func hairRing(
        cx: Double, cy: Double, rx: Double, ry: Double, n: Int, rBase: Double, phase: Double
    ) -> [HairCircle] {
        (0..<n).map { i in
            let a = phase + Double(i) / Double(n) * 2 * .pi
            let r = rBase + 0.6 * Double((i * 7) % 3) / 2
            return HairCircle(x: cx + rx * cos(a), y: cy + ry * sin(a), r: r)
        }
    }

    /// Органическое пятно камуфляжа: кластер кругов.
    private static func blob(_ x: Double, _ y: Double, _ s: Double, _ seed: Int) -> [(Double, Double, Double)] {
        let pts: [(Double, Double, Double)] = [(0, 0, 1), (1.1, 0.3, 0.8), (0.5, 1.0, 0.75), (-0.6, 0.8, 0.7)]
        return pts.enumerated().map { i, p in
            (x + p.0 * s, y + p.1 * s, p.2 * s * (0.9 + 0.2 * Double((seed + i) % 2)))
        }
    }

    // MARK: - Волосы

    static let hairBackCircles: [HairCircle] = {
        var out: [HairCircle] = []
        out.append(contentsOf: hairRing(cx: 55, cy: 25, rx: 21.5, ry: 17.5, n: 18, rBase: 4.6, phase: -.pi / 2))
        out.append(contentsOf: hairRing(cx: 55, cy: 24.5, rx: 14.5, ry: 11.5, n: 13, rBase: 4.8, phase: -.pi / 2 + 0.22))
        out.append(contentsOf: hairRing(cx: 55, cy: 24, rx: 7.5, ry: 6, n: 8, rBase: 4.8, phase: -.pi / 2 + 0.4))
        out.append(HairCircle(x: 55, y: 25, r: 5))
        // боковые кудри, закрывают уши и спускаются к челюсти
        out.append(HairCircle(x: 34, y: 35.5, r: 4.2))
        out.append(HairCircle(x: 36, y: 42, r: 4))
        out.append(HairCircle(x: 37.5, y: 47.5, r: 3.5))
        out.append(HairCircle(x: 76, y: 35.5, r: 4.2))
        out.append(HairCircle(x: 74, y: 42, r: 4))
        out.append(HairCircle(x: 72.5, y: 47.5, r: 3.5))
        return out
    }()

    static let hairShadeCircles: [(Double, Double, Double)] = [
        (44, 30.5, 5), (50, 29, 5.5), (56, 28.5, 5.5), (62, 29.5, 5.3),
        (67, 31.5, 4.8), (39, 34.5, 4.5), (71, 35, 4.4),
    ]

    static let hairFringeCircles: [HairCircle] = [
        (40.5, 34, 3.7), (44.5, 31.5, 3.9), (49, 30, 4.1), (53.5, 29.5, 4.2),
        (58, 29.8, 4.1), (62.5, 31, 4), (66.5, 33, 3.8), (69.8, 35.6, 3.5),
        (42.5, 36.2, 3.1), (47, 34, 3.3), (51.5, 33.3, 3.4), (56, 33.3, 3.4),
        (60.5, 33.8, 3.3), (64.8, 35.5, 3.1),
        (39, 39, 3), (71, 39.5, 3), (38, 43, 2.8), (72, 43.2, 2.8),
    ].map { HairCircle(x: $0.0, y: $0.1, r: $0.2) }

    // MARK: - Лицо и мимика

    private static func path_face() -> Path {
        Path(ellipseIn: CGRect(x: 38.5, y: 30, width: 33, height: 25.2))
    }

    /// Щетина: плотные точки по челюсти, подбородку и над губой.
    private static func stubbleDots() -> [(Double, Double, Double)] {
        var dots: [(Double, Double, Double)] = []
        let a = (44.0, 48.0), b = (55.0, 63.0), c = (66.0, 48.0)
        func quad(_ t: Double) -> (Double, Double) {
            let u = 1 - t
            return (
                u * u * a.0 + 2 * u * t * b.0 + t * t * c.0,
                u * u * a.1 + 2 * u * t * b.1 + t * t * c.1
            )
        }
        let center = (55.0, 44.0)
        func row(_ count: Int, _ scale: Double, _ t0: Double, _ t1: Double, _ seed: Int) {
            for i in 0..<count {
                let t = t0 + ((t1 - t0) / Double(count - 1)) * Double(i)
                    + Double(((i * 29 + seed) % 7) - 3) * 0.004
                let (px, py) = quad(t)
                dots.append((
                    center.0 + (px - center.0) * scale,
                    center.1 + (py - center.1) * scale,
                    0.3 + 0.05 * Double((i * 37 + seed) % 3)
                ))
            }
        }
        row(20, 0.97, 0.05, 0.95, 0)
        row(14, 0.9, 0.14, 0.86, 3)
        row(9, 0.82, 0.24, 0.76, 5)
        for i in 0..<9 {
            let t = 0.08 + (0.84 / 8) * Double(i)
            let u = 1 - t
            let px = u * u * 50 + 2 * u * t * 55 + t * t * 60
            let py = u * u * 47.3 + 2 * u * t * 48.4 + t * t * 47.3
            dots.append((px, py, 0.3))
        }
        return dots
    }

    private static func path_mouth() -> Path {
        var p = Path()
        p.move(to: pt(46.8, 48.9))
        p.addQuadCurve(to: pt(63.2, 48.9), control: pt(55, 52.2))
        p.addQuadCurve(to: pt(55, 54.1), control: pt(62, 53.9))
        p.addQuadCurve(to: pt(46.8, 48.9), control: pt(48, 53.9))
        p.closeSubpath()
        return p
    }

    private static func path_lipTop() -> Path {
        var p = Path()
        p.move(to: pt(46.8, 48.9))
        p.addQuadCurve(to: pt(63.2, 48.9), control: pt(55, 52.2))
        return p
    }

    private static func path_lipBottom() -> Path {
        var p = Path()
        p.move(to: pt(50, 54.7))
        p.addQuadCurve(to: pt(60, 54.7), control: pt(55, 55.7))
        return p
    }

    private static func path_smileL() -> Path {
        var p = Path()
        p.move(to: pt(46, 48.2))
        p.addQuadCurve(to: pt(45.9, 50.4), control: pt(45.3, 49.3))
        return p
    }

    private static func path_smileR() -> Path {
        var p = Path()
        p.move(to: pt(64, 48.2))
        p.addQuadCurve(to: pt(64.1, 50.4), control: pt(64.7, 49.3))
        return p
    }

    // открытый рот («А-а-а!» — вис вниз головой, кувырок в полёте)
    private static func path_mouthOpen() -> Path {
        Path(ellipseIn: CGRect(x: 51.2, y: 48.4, width: 7.6, height: 6.4))
    }

    private static func path_mouthOpenTeeth() -> Path {
        var p = Path()
        p.move(to: pt(51.8, 49.6))
        p.addQuadCurve(to: pt(58.2, 49.6), control: pt(55, 50.6))
        p.addLine(to: pt(58, 50.9))
        p.addQuadCurve(to: pt(52, 50.9), control: pt(55, 51.8))
        p.closeSubpath()
        return p
    }

    private static func path_browL() -> Path {
        var p = Path()
        p.move(to: pt(44.6, 37.6))
        p.addCurve(to: pt(52.4, 36.3), control1: pt(46.4, 35.9), control2: pt(49.8, 35.3))
        p.addCurve(to: pt(52, 37.7), control1: pt(52.6, 36.9), control2: pt(52.4, 37.5))
        p.addCurve(to: pt(45.2, 38.5), control1: pt(49.6, 37.1), control2: pt(46.8, 37.5))
        p.addCurve(to: pt(44.6, 37.6), control1: pt(44.7, 38.3), control2: pt(44.5, 38))
        p.closeSubpath()
        return p
    }

    private static func path_browR() -> Path {
        var p = Path()
        p.move(to: pt(65.4, 37.6))
        p.addCurve(to: pt(57.6, 36.3), control1: pt(63.6, 35.9), control2: pt(60.2, 35.3))
        p.addCurve(to: pt(58, 37.7), control1: pt(57.4, 36.9), control2: pt(57.6, 37.5))
        p.addCurve(to: pt(64.8, 38.5), control1: pt(60.4, 37.1), control2: pt(63.2, 37.5))
        p.addCurve(to: pt(65.4, 37.6), control1: pt(65.3, 38.3), control2: pt(65.5, 38))
        p.closeSubpath()
        return p
    }

    private static func path_nose() -> Path {
        var p = Path()
        p.move(to: pt(53.4, 45.8))
        p.addQuadCurve(to: pt(56.6, 45.8), control: pt(55, 47.4))
        return p
    }

    private static func path_neck() -> Path {
        Path(CGRect(x: 49.5, y: 51, width: 11, height: 11))
    }

    // MARK: - Футболка

    private static func path_torso() -> Path {
        var p = Path()
        p.move(to: pt(40, 59.5))
        p.addCurve(to: pt(27.6, 75.3), control1: pt(33, 62), control2: pt(28.6, 67.5))
        p.addCurve(to: pt(33.8, 80.4), control1: pt(27.4, 78.6), control2: pt(30, 80.6))
        p.addCurve(to: pt(37.7, 77.8), control1: pt(35.9, 80.2), control2: pt(37.3, 79.3))
        p.addCurve(to: pt(38.1, 90.8), control1: pt(37.5, 82), control2: pt(37.2, 86.5))
        p.addCurve(to: pt(55, 93.8), control1: pt(43, 92.8), control2: pt(48, 93.8))
        p.addCurve(to: pt(71.9, 90.8), control1: pt(62, 93.8), control2: pt(67, 92.8))
        p.addCurve(to: pt(72.3, 77.8), control1: pt(72.8, 86.5), control2: pt(72.5, 82))
        p.addCurve(to: pt(76.2, 80.4), control1: pt(72.7, 79.3), control2: pt(74.1, 80.2))
        p.addCurve(to: pt(82.4, 75.3), control1: pt(80, 80.6), control2: pt(82.6, 78.6))
        p.addCurve(to: pt(70, 59.5), control1: pt(81.4, 67.5), control2: pt(77, 62))
        p.addCurve(to: pt(40, 59.5), control1: pt(65, 57.2), control2: pt(45, 57.2))
        p.closeSubpath()
        return p
    }

    private static func path_shadeL() -> Path {
        var p = Path()
        p.move(to: pt(38.1, 74))
        p.addCurve(to: pt(38.4, 90.6), control1: pt(37.6, 80), control2: pt(37.6, 86))
        p.addCurve(to: pt(44, 92.6), control1: pt(40.4, 91.8), control2: pt(42.5, 92.4))
        p.addCurve(to: pt(42.2, 74.5), control1: pt(42.2, 87), control2: pt(41.8, 80))
        p.closeSubpath()
        return p
    }

    private static func path_shadeR() -> Path {
        var p = Path()
        p.move(to: pt(71.9, 74))
        p.addCurve(to: pt(71.6, 90.6), control1: pt(72.4, 80), control2: pt(72.4, 86))
        p.addCurve(to: pt(66, 92.6), control1: pt(69.6, 91.8), control2: pt(67.5, 92.4))
        p.addCurve(to: pt(67.8, 74.5), control1: pt(67.8, 87), control2: pt(68.2, 80))
        p.closeSubpath()
        return p
    }

    // Топографические изолинии.
    private static func path_topo1() -> Path {
        var p = Path()
        p.move(to: pt(39, 60))
        p.addCurve(to: pt(41, 75), control1: pt(43, 64), control2: pt(37.5, 70))
        p.addCurve(to: pt(42.5, 88), control1: pt(44, 79), control2: pt(40, 84))
        p.addCurve(to: pt(42.8, 92.6), control1: pt(43.5, 90), control2: pt(43, 91.5))
        return p
    }

    private static func path_topo2() -> Path {
        var p = Path()
        p.move(to: pt(47, 58))
        p.addCurve(to: pt(47.5, 72), control1: pt(45, 63), control2: pt(50, 67))
        p.addCurve(to: pt(48, 85), control1: pt(45.5, 76), control2: pt(50, 80))
        p.addCurve(to: pt(48.2, 93.2), control1: pt(47, 88), control2: pt(48.5, 91))
        return p
    }

    private static func path_topo3() -> Path {
        var p = Path()
        p.move(to: pt(55, 57.5))
        p.addCurve(to: pt(55.5, 72), control1: pt(57.5, 62), control2: pt(53, 67))
        p.addCurve(to: pt(56, 86), control1: pt(58, 77), control2: pt(54, 81))
        p.addCurve(to: pt(56.2, 93.6), control1: pt(57, 89), control2: pt(56, 92))
        return p
    }

    private static func path_topo4() -> Path {
        var p = Path()
        p.move(to: pt(63, 58))
        p.addCurve(to: pt(63.5, 71), control1: pt(61, 62), control2: pt(66, 66))
        p.addCurve(to: pt(64, 84), control1: pt(61.5, 75), control2: pt(66, 79))
        p.addCurve(to: pt(64.2, 92.8), control1: pt(63, 87), control2: pt(64.5, 90))
        return p
    }

    private static func path_topo5() -> Path {
        var p = Path()
        p.move(to: pt(70.5, 60))
        p.addCurve(to: pt(71, 74), control1: pt(72.5, 64), control2: pt(68.5, 69))
        p.addCurve(to: pt(71.5, 86), control1: pt(73, 78), control2: pt(70, 82))
        p.addCurve(to: pt(71.9, 91), control1: pt(72.3, 88), control2: pt(71.8, 90))
        return p
    }

    private static func path_topo6() -> Path {
        var p = Path()
        p.move(to: pt(43, 68))
        p.addCurve(to: pt(51, 70), control1: pt(46, 66.5), control2: pt(49.5, 67.5))
        return p
    }

    private static func path_topo7() -> Path {
        var p = Path()
        p.move(to: pt(30, 68))
        p.addCurve(to: pt(32.5, 79), control1: pt(32, 72), control2: pt(30.5, 75))
        return p
    }

    private static func path_topo8() -> Path {
        var p = Path()
        p.move(to: pt(80, 68))
        p.addCurve(to: pt(77.5, 79), control1: pt(78, 72), control2: pt(79.5, 75))
        return p
    }

    private static func path_topoIsland() -> Path {
        var p = Path()
        p.move(to: pt(57, 72))
        p.addCurve(to: pt(63, 74), control1: pt(59.5, 70.5), control2: pt(62.5, 71.5))
        p.addCurve(to: pt(58.5, 78), control1: pt(63.5, 76.5), control2: pt(61, 78.5))
        p.addCurve(to: pt(57, 72), control1: pt(56, 77.5), control2: pt(55.5, 73.5))
        p.closeSubpath()
        return p
    }

    private static func path_topoX1() -> Path {
        var p = Path()
        p.move(to: pt(42.4, 62.6))
        p.addLine(to: pt(44.2, 64.4))
        p.move(to: pt(44.2, 62.6))
        p.addLine(to: pt(42.4, 64.4))
        return p
    }

    private static func path_topoX2() -> Path {
        var p = Path()
        p.move(to: pt(65.6, 86))
        p.addLine(to: pt(67.4, 87.8))
        p.move(to: pt(67.4, 86))
        p.addLine(to: pt(65.6, 87.8))
        return p
    }

    private static func path_topoRing() -> Path {
        Path(ellipseIn: CGRect(x: 34.8, y: 72.4, width: 2.2, height: 2.2))
    }

    private static func path_hemLine() -> Path {
        var p = Path()
        p.move(to: pt(39.6, 89.2))
        p.addCurve(to: pt(70.4, 89.2), control1: pt(48.5, 92), control2: pt(61.5, 92))
        return p
    }

    private static func path_sleeveLineL() -> Path {
        var p = Path()
        p.move(to: pt(28.3, 77.2))
        p.addCurve(to: pt(36.9, 78.5), control1: pt(30.2, 79), control2: pt(33.4, 79.5))
        return p
    }

    private static func path_sleeveLineR() -> Path {
        var p = Path()
        p.move(to: pt(81.7, 77.2))
        p.addCurve(to: pt(73.1, 78.5), control1: pt(79.8, 79), control2: pt(76.6, 79.5))
        return p
    }

    // MARK: - Руки

    private static func path_armL() -> Path {
        var p = Path()
        p.move(to: pt(30.2, 78.8))
        p.addCurve(to: pt(29.9, 89.6), control1: pt(29.3, 83), control2: pt(29.2, 86.9))
        p.addCurve(to: pt(35.2, 89.6), control1: pt(31.2, 91.1), control2: pt(33.9, 91.1))
        p.addCurve(to: pt(36.8, 78.3), control1: pt(35.8, 85.7), control2: pt(36.2, 81.7))
        p.addCurve(to: pt(30.2, 78.8), control1: pt(34.6, 79.9), control2: pt(32.2, 79.9))
        p.closeSubpath()
        return p
    }

    private static func path_armR() -> Path {
        var p = Path()
        p.move(to: pt(79.8, 78.8))
        p.addCurve(to: pt(80.1, 89.6), control1: pt(80.7, 83), control2: pt(80.8, 86.9))
        p.addCurve(to: pt(74.8, 89.6), control1: pt(78.8, 91.1), control2: pt(76.1, 91.1))
        p.addCurve(to: pt(73.2, 78.3), control1: pt(74.2, 85.7), control2: pt(73.8, 81.7))
        p.addCurve(to: pt(79.8, 78.8), control1: pt(75.4, 79.9), control2: pt(77.8, 79.9))
        p.closeSubpath()
        return p
    }

    // MARK: - Наушники

    private static func path_phoneBand() -> Path {
        var p = Path()
        p.move(to: pt(43.5, 54.5))
        p.addCurve(to: pt(55, 63.4), control1: pt(45.5, 60.5), control2: pt(50, 63.2))
        p.addCurve(to: pt(66.5, 54.5), control1: pt(60, 63.2), control2: pt(64.5, 60.5))
        p.addLine(to: pt(63.4, 54.5))
        p.addCurve(to: pt(55, 61), control1: pt(61.8, 59), control2: pt(58.5, 60.9))
        p.addCurve(to: pt(46.6, 54.5), control1: pt(51.5, 60.9), control2: pt(48.2, 59))
        p.closeSubpath()
        return p
    }

    // MARK: - Шорты и карманы

    private static func path_shorts() -> Path {
        var p = Path()
        p.move(to: pt(39, 87))
        p.addCurve(to: pt(36.2, 108.3), control1: pt(37, 93.5), control2: pt(36, 101))
        p.addCurve(to: pt(52.4, 109.4), control1: pt(41, 110.3), control2: pt(48, 110.3))
        p.addCurve(to: pt(55, 102.8), control1: pt(53.4, 107), control2: pt(54, 104.6))
        p.addCurve(to: pt(57.6, 109.4), control1: pt(56, 104.6), control2: pt(56.6, 107))
        p.addCurve(to: pt(73.8, 108.3), control1: pt(62, 110.3), control2: pt(69, 110.3))
        p.addCurve(to: pt(71, 87), control1: pt(74, 101), control2: pt(73, 93.5))
        p.addCurve(to: pt(39, 87), control1: pt(61, 90), control2: pt(49, 90))
        p.closeSubpath()
        return p
    }

    private static func path_pocketL() -> Path {
        var p = Path()
        p.move(to: pt(32.4, 95))
        p.addCurve(to: pt(31.9, 106.6), control1: pt(31.2, 98.6), control2: pt(31, 103.2))
        p.addCurve(to: pt(42.8, 106.6), control1: pt(34.8, 108.2), control2: pt(40.2, 108.2))
        p.addCurve(to: pt(42.6, 95), control1: pt(43.3, 102.8), control2: pt(43.1, 98.4))
        p.addCurve(to: pt(32.4, 95), control1: pt(39.4, 94), control2: pt(35.4, 94))
        p.closeSubpath()
        return p
    }

    private static func path_flapL() -> Path {
        var p = Path()
        p.move(to: pt(32.5, 94.9))
        p.addCurve(to: pt(42.7, 94.9), control1: pt(35.5, 93.9), control2: pt(39.6, 93.9))
        p.addLine(to: pt(42.8, 98.5))
        p.addCurve(to: pt(32.3, 98.5), control1: pt(39.5, 99.5), control2: pt(35.6, 99.5))
        p.closeSubpath()
        return p
    }

    private static func path_pocketR() -> Path {
        var p = Path()
        p.move(to: pt(77.6, 95))
        p.addCurve(to: pt(78.1, 106.6), control1: pt(78.8, 98.6), control2: pt(79, 103.2))
        p.addCurve(to: pt(67.2, 106.6), control1: pt(75.2, 108.2), control2: pt(69.8, 108.2))
        p.addCurve(to: pt(67.4, 95), control1: pt(66.7, 102.8), control2: pt(66.9, 98.4))
        p.addCurve(to: pt(77.6, 95), control1: pt(70.6, 94), control2: pt(74.6, 94))
        p.closeSubpath()
        return p
    }

    private static func path_flapR() -> Path {
        var p = Path()
        p.move(to: pt(77.5, 94.9))
        p.addCurve(to: pt(67.3, 94.9), control1: pt(74.5, 93.9), control2: pt(70.4, 93.9))
        p.addLine(to: pt(67.2, 98.5))
        p.addCurve(to: pt(77.7, 98.5), control1: pt(70.5, 99.5), control2: pt(74.4, 99.5))
        p.closeSubpath()
        return p
    }

    private static func path_pleatL() -> Path {
        var p = Path()
        p.move(to: pt(37.5, 100.8))
        p.addLine(to: pt(37.5, 105.6))
        return p
    }

    private static func path_pleatR() -> Path {
        var p = Path()
        p.move(to: pt(72.5, 100.8))
        p.addLine(to: pt(72.5, 105.6))
        return p
    }

    // MARK: - Ноги и кроссовки

    private static func path_legL() -> Path {
        var p = Path()
        p.move(to: pt(42.2, 106))
        p.addLine(to: pt(50.4, 106))
        p.addCurve(to: pt(49.6, 118.5), control1: pt(50.7, 110.5), control2: pt(50.4, 114.5))
        p.addLine(to: pt(43.2, 118.5))
        p.addCurve(to: pt(42.2, 106), control1: pt(42.2, 114.5), control2: pt(42, 110.5))
        p.closeSubpath()
        return p
    }

    private static func path_legR() -> Path {
        var p = Path()
        p.move(to: pt(59.6, 106))
        p.addLine(to: pt(67.8, 106))
        p.addCurve(to: pt(66.8, 118.5), control1: pt(68, 110.5), control2: pt(67.8, 114.5))
        p.addLine(to: pt(60.4, 118.5))
        p.addCurve(to: pt(59.6, 106), control1: pt(59.6, 114.5), control2: pt(59.3, 110.5))
        p.closeSubpath()
        return p
    }

    private static func path_shoeL() -> Path {
        var p = Path()
        p.move(to: pt(36.6, 129.8))
        p.addCurve(to: pt(44.6, 118.4), control1: pt(36.2, 123.8), control2: pt(39.2, 118.8))
        p.addCurve(to: pt(54.5, 125.6), control1: pt(50.2, 118), control2: pt(54, 121))
        p.addCurve(to: pt(48, 132), control1: pt(55, 129.4), control2: pt(53.6, 131.6))
        p.addCurve(to: pt(36.6, 129.8), control1: pt(41.8, 132.4), control2: pt(36.9, 131.6))
        p.closeSubpath()
        return p
    }

    private static func path_soleL() -> Path {
        var p = Path()
        p.move(to: pt(37, 129.3))
        p.addCurve(to: pt(54.1, 129.2), control1: pt(41, 131.6), control2: pt(50.4, 131.8))
        p.addCurve(to: pt(54.2, 132.8), control1: pt(54.6, 130.6), control2: pt(54.6, 131.8))
        p.addCurve(to: pt(37.4, 132.6), control1: pt(48, 134.6), control2: pt(42, 134.4))
        p.addCurve(to: pt(37, 129.3), control1: pt(36.9, 131.6), control2: pt(36.8, 130.4))
        p.closeSubpath()
        return p
    }

    private static func path_soleEdgeL() -> Path {
        var p = Path()
        p.move(to: pt(38, 133.4))
        p.addCurve(to: pt(53.6, 133.2), control1: pt(43, 134.7), control2: pt(49.6, 134.7))
        return p
    }

    private static func path_laceL() -> Path {
        var p = Path()
        p.move(to: pt(41, 122.4))
        p.addCurve(to: pt(50, 122.4), control1: pt(43.5, 123.4), control2: pt(47.5, 123.4))
        p.move(to: pt(41.2, 125.2))
        p.addCurve(to: pt(49.8, 125.2), control1: pt(43.7, 126.2), control2: pt(47.3, 126.2))
        return p
    }

    private static func path_collarL() -> Path {
        var p = Path()
        p.move(to: pt(41.5, 119.4))
        p.addCurve(to: pt(50.4, 119.5), control1: pt(44, 118.7), control2: pt(48, 118.7))
        return p
    }

    private static func path_shoeR() -> Path {
        var p = Path()
        p.move(to: pt(73.4, 129.8))
        p.addCurve(to: pt(65.4, 118.4), control1: pt(73.8, 123.8), control2: pt(70.8, 118.8))
        p.addCurve(to: pt(55.5, 125.6), control1: pt(59.8, 118), control2: pt(56, 121))
        p.addCurve(to: pt(62, 132), control1: pt(55, 129.4), control2: pt(56.4, 131.6))
        p.addCurve(to: pt(73.4, 129.8), control1: pt(68.2, 132.4), control2: pt(73.1, 131.6))
        p.closeSubpath()
        return p
    }

    private static func path_soleR() -> Path {
        var p = Path()
        p.move(to: pt(73, 129.3))
        p.addCurve(to: pt(55.9, 129.2), control1: pt(69, 131.6), control2: pt(59.6, 131.8))
        p.addCurve(to: pt(55.8, 132.8), control1: pt(55.4, 130.6), control2: pt(55.4, 131.8))
        p.addCurve(to: pt(72.6, 132.6), control1: pt(62, 134.6), control2: pt(68, 134.4))
        p.addCurve(to: pt(73, 129.3), control1: pt(73.1, 131.6), control2: pt(73.2, 130.4))
        p.closeSubpath()
        return p
    }

    private static func path_soleEdgeR() -> Path {
        var p = Path()
        p.move(to: pt(72, 133.4))
        p.addCurve(to: pt(56.4, 133.2), control1: pt(67, 134.7), control2: pt(60.4, 134.7))
        return p
    }

    private static func path_laceR() -> Path {
        var p = Path()
        p.move(to: pt(60, 122.4))
        p.addCurve(to: pt(69, 122.4), control1: pt(62.5, 123.4), control2: pt(66.5, 123.4))
        p.move(to: pt(60.2, 125.2))
        p.addCurve(to: pt(68.8, 125.2), control1: pt(62.7, 126.2), control2: pt(66.3, 126.2))
        return p
    }

    private static func path_collarR() -> Path {
        var p = Path()
        p.move(to: pt(59.6, 119.5))
        p.addCurve(to: pt(68.5, 119.4), control1: pt(62, 118.7), control2: pt(66, 118.7))
        return p
    }

    // MARK: - Глаза (слой эффектов)

    static let eyeL = CGPoint(x: 47.8, y: 42.6)
    static let eyeR = CGPoint(x: 62.2, y: 42.6)

    // MARK: - Сборка (порядок 1:1 с buddy-art.js)
    // Разбито на маленькие функции: один гигантский литерал массива
    // взрывает тайпчекер Swift в release-сборке (WMO).

    static let pieces: [Piece] = makePieces(openMouth: false)

    /// Вариант с открытым ртом: вис вниз головой и кувырок в полёте (лист C).
    static let piecesOpenMouth: [Piece] = makePieces(openMouth: true)

    private static func makePieces(openMouth: Bool) -> [Piece] {
        var out: [Piece] = []
        appendHairAndLegs(&out)
        appendFootwear(&out)
        appendShorts(&out)
        appendPockets(&out)
        appendArmsAndTorso(&out)
        appendShirtDetails(&out)
        appendFace(&out, openMouth: openMouth)
        appendPhonesAndFringe(&out)
        return out
    }

    private static func appendHairAndLegs(_ out: inout [Piece]) {
        out.append(Piece(
            name: "hairBack", path: circles(hairBackCircles),
            base: hairBase, top: hairTop, outlined: true, glassVisible: true,
            hairCircles: hairBackCircles, hairSeed: 20
        ))
        out.append(Piece(
            name: "hairShade", path: circles(hairShadeCircles),
            base: hairDark, top: hairDark, outlined: false, glassVisible: false, opacity: 0.45
        ))
        out.append(Piece(name: "legL", path: path_legL(), base: skinBase, top: skinTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "legR", path: path_legR(), base: skinBase, top: skinTop, outlined: true, glassVisible: true))
    }

    private static func appendFootwear(_ out: inout [Piece]) {
        out.append(Piece(name: "shoeL", path: path_shoeL(), base: shoeBase, top: shoeTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "soleL", path: path_soleL(), base: soleBase, top: soleTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "soleEdgeL", path: path_soleEdgeL(), base: soleHi, top: soleHi, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.8, opacity: 0.6))
        out.append(Piece(name: "laceL", path: path_laceL(), base: laceColor, top: laceColor, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 1.0, opacity: 0.95))
        out.append(Piece(name: "collarL", path: path_collarL(), base: laceColor, top: laceColor, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.7, opacity: 0.6))
        out.append(Piece(name: "shoeR", path: path_shoeR(), base: shoeBase, top: shoeTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "soleR", path: path_soleR(), base: soleBase, top: soleTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "soleEdgeR", path: path_soleEdgeR(), base: soleHi, top: soleHi, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.8, opacity: 0.6))
        out.append(Piece(name: "laceR", path: path_laceR(), base: laceColor, top: laceColor, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 1.0, opacity: 0.95))
        out.append(Piece(name: "collarR", path: path_collarR(), base: laceColor, top: laceColor, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.7, opacity: 0.6))
    }

    private static func camoDarkCircles() -> [(Double, Double, Double)] {
        var list: [(Double, Double, Double)] = []
        list.append(contentsOf: blob(42, 88.5, 2.2, 1))
        list.append(contentsOf: blob(53, 91.5, 2.4, 2))
        list.append(contentsOf: blob(64, 88.5, 2.1, 3))
        list.append(contentsOf: blob(70, 95, 2.2, 4))
        list.append(contentsOf: blob(46, 97.5, 2.3, 5))
        list.append(contentsOf: blob(58, 99.5, 2.4, 6))
        list.append(contentsOf: blob(66, 104, 2.1, 7))
        list.append(contentsOf: blob(50, 105, 2.2, 8))
        list.append(contentsOf: blob(40, 103, 1.9, 9))
        return list
    }

    private static func camoBrownCircles() -> [(Double, Double, Double)] {
        var list: [(Double, Double, Double)] = []
        list.append(contentsOf: blob(49, 94, 2.0, 10))
        list.append(contentsOf: blob(64, 92, 1.9, 11))
        list.append(contentsOf: blob(41, 99, 1.8, 12))
        list.append(contentsOf: blob(56, 103.5, 1.9, 13))
        list.append(contentsOf: blob(70, 107, 1.8, 14))
        return list
    }

    private static func camoLightCircles() -> [(Double, Double, Double)] {
        var list: [(Double, Double, Double)] = []
        list.append(contentsOf: blob(47, 89.5, 1.7, 15))
        list.append(contentsOf: blob(60, 94.5, 1.8, 16))
        list.append(contentsOf: blob(43, 94.5, 1.6, 17))
        list.append(contentsOf: blob(54, 97, 1.7, 18))
        list.append(contentsOf: blob(68, 99, 1.7, 19))
        list.append(contentsOf: blob(45, 106.5, 1.6, 20))
        list.append(contentsOf: blob(62, 107, 1.6, 21))
        return list
    }

    private static func appendShorts(_ out: inout [Piece]) {
        out.append(Piece(name: "shorts", path: path_shorts(), base: shortsBase, top: shortsTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "camoDark", path: circles(camoDarkCircles()), base: camoDarkColor, top: camoDarkColor, outlined: false, glassVisible: false, clip: "shorts"))
        out.append(Piece(name: "camoBrown", path: circles(camoBrownCircles()), base: camoBrownColor, top: camoBrownColor, outlined: false, glassVisible: false, clip: "shorts"))
        out.append(Piece(name: "camoLight", path: circles(camoLightCircles()), base: camoLightColor, top: camoLightColor, outlined: false, glassVisible: false, clip: "shorts"))
    }

    private static func appendPockets(_ out: inout [Piece]) {
        var camoL: [(Double, Double, Double)] = []
        camoL.append(contentsOf: blob(35, 101.5, 1.6, 22))
        camoL.append(contentsOf: blob(39.5, 104.5, 1.4, 23))
        var camoR: [(Double, Double, Double)] = []
        camoR.append(contentsOf: blob(73, 101.5, 1.6, 24))
        camoR.append(contentsOf: blob(69.5, 104.5, 1.4, 25))

        out.append(Piece(name: "pocketL", path: path_pocketL(), base: shortsBase, top: shortsTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "pocketCamoL", path: circles(camoL), base: camoDarkColor, top: camoDarkColor, outlined: false, glassVisible: false, clip: "pocketL"))
        out.append(Piece(name: "flapL", path: path_flapL(), base: shortsBase, top: shortsTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "pocketPleatL", path: path_pleatL(), base: pleatColor, top: pleatColor, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.7, opacity: 0.5))
        out.append(Piece(name: "buttonL", path: circles([(37.5, 99.7, 0.7)]), base: pleatColor, top: pleatColor, outlined: false, glassVisible: false))
        out.append(Piece(name: "pocketR", path: path_pocketR(), base: shortsBase, top: shortsTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "pocketCamoR", path: circles(camoR), base: camoDarkColor, top: camoDarkColor, outlined: false, glassVisible: false, clip: "pocketR"))
        out.append(Piece(name: "flapR", path: path_flapR(), base: shortsBase, top: shortsTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "pocketPleatR", path: path_pleatR(), base: pleatColor, top: pleatColor, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.7, opacity: 0.5))
        out.append(Piece(name: "buttonR", path: circles([(72.5, 99.7, 0.7)]), base: pleatColor, top: pleatColor, outlined: false, glassVisible: false))
    }

    private static func appendArmsAndTorso(_ out: inout [Piece]) {
        out.append(Piece(name: "neck", path: path_neck(), base: skinBase, top: skinTop, outlined: false, glassVisible: true))
        out.append(Piece(name: "armL", path: path_armL(), base: skinBase, top: skinTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "handL", path: circles([(32.5, 92.2, 4.1), (35.5, 90.5, 1.6)]), base: skinBase, top: skinTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "armR", path: path_armR(), base: skinBase, top: skinTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "handR", path: circles([(77.5, 92.2, 4.1), (74.5, 90.5, 1.6)]), base: skinBase, top: skinTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "torso", path: path_torso(), base: shirtBase, top: shirtTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "shadeL", path: path_shadeL(), base: shirtShade, top: shirtShade, outlined: false, glassVisible: false, opacity: 0.35, clip: "torso"))
        out.append(Piece(name: "shadeR", path: path_shadeR(), base: shirtShade, top: shirtShade, outlined: false, glassVisible: false, opacity: 0.35, clip: "torso"))
    }

    private static func topoPiece(_ name: String, _ path: Path, dashed: Bool = false, clipped: Bool = true) -> Piece {
        Piece(
            name: name, path: path, base: topoColor, top: topoColor,
            outlined: false, glassVisible: false, strokeOnly: true,
            lineWidth: 0.6, opacity: 0.38,
            dash: dashed ? [2, 1.5] : [],
            clip: clipped ? "torso" : nil
        )
    }

    private static func appendShirtDetails(_ out: inout [Piece]) {
        out.append(topoPiece("topo1", path_topo1()))
        out.append(topoPiece("topo2", path_topo2(), dashed: true))
        out.append(topoPiece("topo3", path_topo3()))
        out.append(topoPiece("topo4", path_topo4()))
        out.append(topoPiece("topo5", path_topo5(), dashed: true))
        out.append(topoPiece("topo6", path_topo6()))
        out.append(topoPiece("topo7", path_topo7()))
        out.append(topoPiece("topo8", path_topo8()))
        out.append(topoPiece("topoIsland", path_topoIsland()))
        out.append(Piece(name: "topoX1", path: path_topoX1(), base: topoColor, top: topoColor, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.8, opacity: 0.55))
        out.append(Piece(name: "topoX2", path: path_topoX2(), base: topoColor, top: topoColor, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.8, opacity: 0.55))
        out.append(topoPiece("topoRing", path_topoRing(), clipped: false))
        out.append(Piece(name: "hemLine", path: path_hemLine(), base: topoColor, top: topoColor, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.7, opacity: 0.3))
        out.append(Piece(name: "sleeveLineL", path: path_sleeveLineL(), base: topoColor, top: topoColor, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.7, opacity: 0.35))
        out.append(Piece(name: "sleeveLineR", path: path_sleeveLineR(), base: topoColor, top: topoColor, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.7, opacity: 0.35))
    }

    private static func appendFace(_ out: inout [Piece], openMouth: Bool) {
        out.append(Piece(name: "phoneBand", path: path_phoneBand(), base: phonesBase, top: phonesTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "face", path: path_face(), base: skinBase, top: skinTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "frecklesL", path: circles([(44.3, 45.6, 0.32), (46.3, 46.9, 0.3), (43.1, 47.7, 0.3)]), base: freckleColor, top: freckleColor, outlined: false, glassVisible: false, opacity: 0.8))
        out.append(Piece(name: "frecklesR", path: circles([(65.7, 45.6, 0.32), (63.7, 46.9, 0.3), (66.9, 47.7, 0.3)]), base: freckleColor, top: freckleColor, outlined: false, glassVisible: false, opacity: 0.8))
        out.append(Piece(name: "stubble", path: circles(stubbleDots()), base: stubbleColor, top: stubbleColor, outlined: false, glassVisible: false, opacity: 0.65))
        if openMouth {
            out.append(Piece(name: "mouth", path: path_mouthOpen(), base: mouthBase, top: mouthTop, outlined: true, glassVisible: false))
            out.append(Piece(name: "teeth", path: path_mouthOpenTeeth(), base: teethBase, top: teethTop, outlined: false, glassVisible: false))
        } else {
            out.append(Piece(name: "mouth", path: path_mouth(), base: teethBase, top: teethTop, outlined: true, glassVisible: false))
            out.append(Piece(name: "lipTop", path: path_lipTop(), base: ink, top: ink, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.8, opacity: 0.6))
            out.append(Piece(name: "lipBottom", path: path_lipBottom(), base: noseColor, top: noseColor, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.8, opacity: 0.5))
            out.append(Piece(name: "smileL", path: path_smileL(), base: ink, top: ink, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.9, opacity: 0.55))
            out.append(Piece(name: "smileR", path: path_smileR(), base: ink, top: ink, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.9, opacity: 0.55))
        }
    }

    private static func appendPhonesAndFringe(_ out: inout [Piece]) {
        out.append(Piece(name: "cupL", path: rotEllipse(41.5, 59.5, 5.8, 6.8, -14), base: phonesBase, top: phonesTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "cupRingL", path: rotEllipse(41.5, 59.7, 3.6, 4.4, -14), base: phonesRing, top: phonesRing, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.9, opacity: 0.9))
        out.append(Piece(name: "cupHiL", path: arcPath(cx: 40.9, cy: 57, r: 1.7, a0deg: 200, sweepdeg: 95), base: phonesHi, top: phonesHi, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.8, opacity: 0.7))
        out.append(Piece(name: "cupR", path: rotEllipse(68.5, 59.5, 5.8, 6.8, 14), base: phonesBase, top: phonesTop, outlined: true, glassVisible: true))
        out.append(Piece(name: "cupRingR", path: rotEllipse(68.5, 59.7, 3.6, 4.4, 14), base: phonesRing, top: phonesRing, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.9, opacity: 0.9))
        out.append(Piece(name: "cupHiR", path: arcPath(cx: 69.1, cy: 57, r: 1.7, a0deg: 245, sweepdeg: 95), base: phonesHi, top: phonesHi, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 0.8, opacity: 0.7))
        out.append(Piece(
            name: "hairFringe", path: circles(hairFringeCircles),
            base: hairBase, top: hairTop, outlined: true, glassVisible: true,
            hairCircles: hairFringeCircles, hairSeed: 140
        ))
        out.append(Piece(name: "browL", path: path_browL(), base: browColor, top: browColor, outlined: false, glassVisible: false))
        out.append(Piece(name: "browR", path: path_browR(), base: browColor, top: browColor, outlined: false, glassVisible: false))
        out.append(Piece(name: "nose", path: path_nose(), base: noseColor, top: noseColor, outlined: false, glassVisible: false, strokeOnly: true, lineWidth: 1.2))
    }
}
