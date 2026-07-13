import SwiftUI

// Сгенерировано из vknight.py — векторный стикер-рыцарь (viewBox 100×116).
enum KnightArt {
    static let viewW: CGFloat = 100
    static let viewH: CGFloat = 116

    struct Piece {
        let name: String
        let path: Path
        let base: Color
        let top: Color
        let gloss: Double
        let glassVisible: Bool
    }

    private static func pt(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: x, y: y)
    }

    private static func path_sword() -> Path {
        var p = Path()
        p.move(to: pt(67.0, 49.0))
        p.addCurve(to: pt(70.0, 36.0), control1: pt(63.0, 45.0), control2: pt(64.0, 38.0))
        p.addLine(to: pt(86.0, 6.0))
        p.addLine(to: pt(94.0, 1.0))
        p.addLine(to: pt(97.0, 5.0))
        p.addLine(to: pt(96.0, 12.0))
        p.addLine(to: pt(81.0, 45.0))
        p.addCurve(to: pt(67.0, 49.0), control1: pt(78.0, 50.0), control2: pt(71.0, 52.0))
        p.closeSubpath()
        return p
    }

    private static func path_fuller() -> Path {
        var p = Path()
        p.move(to: pt(73.0, 40.0))
        p.addLine(to: pt(87.0, 11.0))
        p.addLine(to: pt(90.0, 9.0))
        p.addLine(to: pt(91.0, 13.0))
        p.addLine(to: pt(78.0, 43.0))
        p.addCurve(to: pt(73.0, 40.0), control1: pt(76.0, 45.0), control2: pt(73.0, 43.0))
        p.closeSubpath()
        return p
    }

    private static func path_edge() -> Path {
        var p = Path()
        p.move(to: pt(69.0, 38.0))
        p.addLine(to: pt(85.0, 8.0))
        p.addLine(to: pt(87.0, 6.0))
        p.addLine(to: pt(72.0, 42.0))
        p.addCurve(to: pt(69.0, 38.0), control1: pt(70.0, 44.0), control2: pt(68.0, 41.0))
        p.closeSubpath()
        return p
    }

    private static func path_hilt() -> Path {
        var p = Path()
        p.move(to: pt(62.0, 55.0))
        p.addCurve(to: pt(66.0, 44.0), control1: pt(59.0, 51.0), control2: pt(61.0, 45.0))
        p.addLine(to: pt(81.0, 41.0))
        p.addCurve(to: pt(84.0, 49.0), control1: pt(86.0, 40.0), control2: pt(88.0, 46.0))
        p.addLine(to: pt(70.0, 56.0))
        p.addCurve(to: pt(62.0, 55.0), control1: pt(67.0, 58.0), control2: pt(63.0, 58.0))
        p.closeSubpath()
        return p
    }

    private static func path_cape() -> Path {
        var p = Path()
        p.move(to: pt(52.0, 42.0))
        p.addCurve(to: pt(78.0, 74.0), control1: pt(68.0, 45.0), control2: pt(79.0, 58.0))
        p.addCurve(to: pt(61.0, 108.0), control1: pt(77.0, 90.0), control2: pt(71.0, 102.0))
        p.addLine(to: pt(64.0, 96.0))
        p.addCurve(to: pt(56.0, 90.0), control1: pt(59.0, 99.0), control2: pt(55.0, 95.0))
        p.addLine(to: pt(57.0, 84.0))
        p.addCurve(to: pt(46.0, 50.0), control1: pt(52.0, 74.0), control2: pt(50.0, 58.0))
        p.closeSubpath()
        return p
    }

    private static func path_legB() -> Path {
        var p = Path()
        p.move(to: pt(49.0, 82.0))
        p.addCurve(to: pt(59.0, 89.0), control1: pt(55.0, 82.0), control2: pt(59.0, 85.0))
        p.addLine(to: pt(58.0, 96.0))
        p.addCurve(to: pt(52.0, 102.0), control1: pt(58.0, 100.0), control2: pt(55.0, 102.0))
        p.addCurve(to: pt(46.0, 95.0), control1: pt(48.0, 102.0), control2: pt(46.0, 99.0))
        p.addLine(to: pt(47.0, 87.0))
        p.addCurve(to: pt(49.0, 82.0), control1: pt(47.0, 84.0), control2: pt(47.0, 82.0))
        p.closeSubpath()
        return p
    }

    private static func path_footB() -> Path {
        var p = Path()
        p.move(to: pt(42.0, 97.0))
        p.addCurve(to: pt(57.0, 100.0), control1: pt(47.0, 95.0), control2: pt(55.0, 96.0))
        p.addCurve(to: pt(49.0, 105.0), control1: pt(58.0, 103.0), control2: pt(54.0, 105.0))
        p.addCurve(to: pt(42.0, 97.0), control1: pt(44.0, 105.0), control2: pt(41.0, 102.0))
        p.closeSubpath()
        return p
    }

    private static func path_legF() -> Path {
        var p = Path()
        p.move(to: pt(33.0, 82.0))
        p.addCurve(to: pt(45.0, 89.0), control1: pt(40.0, 82.0), control2: pt(45.0, 85.0))
        p.addLine(to: pt(44.0, 98.0))
        p.addCurve(to: pt(36.0, 105.0), control1: pt(44.0, 103.0), control2: pt(40.0, 105.0))
        p.addCurve(to: pt(29.0, 97.0), control1: pt(32.0, 105.0), control2: pt(29.0, 102.0))
        p.addLine(to: pt(30.0, 87.0))
        p.addCurve(to: pt(33.0, 82.0), control1: pt(30.0, 84.0), control2: pt(31.0, 82.0))
        p.closeSubpath()
        return p
    }

    private static func path_footF() -> Path {
        var p = Path()
        p.move(to: pt(18.0, 102.0))
        p.addCurve(to: pt(42.0, 101.0), control1: pt(24.0, 96.0), control2: pt(38.0, 96.0))
        p.addCurve(to: pt(30.0, 108.0), control1: pt(44.0, 105.0), control2: pt(38.0, 108.0))
        p.addCurve(to: pt(18.0, 102.0), control1: pt(24.0, 108.0), control2: pt(19.0, 106.0))
        p.closeSubpath()
        return p
    }

    private static func path_torso() -> Path {
        var p = Path()
        p.move(to: pt(29.0, 52.0))
        p.addCurve(to: pt(48.0, 41.0), control1: pt(31.0, 45.0), control2: pt(40.0, 41.0))
        p.addCurve(to: pt(66.0, 54.0), control1: pt(58.0, 41.0), control2: pt(65.0, 46.0))
        p.addCurve(to: pt(58.0, 86.0), control1: pt(67.0, 66.0), control2: pt(63.0, 79.0))
        p.addCurve(to: pt(32.0, 84.0), control1: pt(49.0, 90.0), control2: pt(37.0, 90.0))
        p.addCurve(to: pt(29.0, 52.0), control1: pt(27.0, 75.0), control2: pt(27.0, 62.0))
        p.closeSubpath()
        return p
    }

    private static func path_belt() -> Path {
        var p = Path()
        p.move(to: pt(30.0, 76.0))
        p.addCurve(to: pt(62.0, 75.0), control1: pt(38.0, 82.0), control2: pt(56.0, 82.0))
        p.addCurve(to: pt(56.0, 86.0), control1: pt(62.0, 80.0), control2: pt(60.0, 84.0))
        p.addCurve(to: pt(33.0, 85.0), control1: pt(46.0, 89.0), control2: pt(37.0, 88.0))
        p.addCurve(to: pt(30.0, 76.0), control1: pt(30.0, 82.0), control2: pt(29.0, 79.0))
        p.closeSubpath()
        return p
    }

    private static func path_arm() -> Path {
        var p = Path()
        p.move(to: pt(20.0, 60.0))
        p.addCurve(to: pt(18.0, 84.0), control1: pt(15.0, 67.0), control2: pt(14.0, 76.0))
        p.addCurve(to: pt(27.0, 84.0), control1: pt(20.0, 88.0), control2: pt(26.0, 88.0))
        p.addCurve(to: pt(29.0, 62.0), control1: pt(25.0, 76.0), control2: pt(26.0, 68.0))
        p.closeSubpath()
        return p
    }

    private static func path_paw() -> Path {
        var p = Path()
        p.move(to: pt(16.0, 84.0))
        p.addCurve(to: pt(14.0, 97.0), control1: pt(11.0, 87.0), control2: pt(10.0, 93.0))
        p.addCurve(to: pt(27.0, 96.0), control1: pt(17.0, 100.0), control2: pt(24.0, 100.0))
        p.addCurve(to: pt(24.0, 84.0), control1: pt(29.0, 92.0), control2: pt(28.0, 87.0))
        p.addCurve(to: pt(16.0, 84.0), control1: pt(21.0, 82.0), control2: pt(18.0, 82.0))
        p.closeSubpath()
        return p
    }

    private static func path_claws() -> Path {
        var p = Path()
        p.move(to: pt(13.0, 96.0))
        p.addCurve(to: pt(14.0, 108.0), control1: pt(11.0, 101.0), control2: pt(12.0, 106.0))
        p.addCurve(to: pt(17.0, 98.0), control1: pt(15.0, 104.0), control2: pt(16.0, 100.0))
        p.move(to: pt(18.0, 99.0))
        p.addCurve(to: pt(21.0, 111.0), control1: pt(17.0, 104.0), control2: pt(18.0, 109.0))
        p.addCurve(to: pt(22.0, 99.0), control1: pt(21.0, 106.0), control2: pt(22.0, 102.0))
        p.move(to: pt(23.0, 98.0))
        p.addCurve(to: pt(28.0, 108.0), control1: pt(23.0, 103.0), control2: pt(25.0, 107.0))
        p.addCurve(to: pt(26.0, 97.0), control1: pt(27.0, 104.0), control2: pt(27.0, 100.0))
        p.closeSubpath()
        return p
    }

    private static func path_pauldron() -> Path {
        var p = Path()
        p.move(to: pt(6.0, 52.0))
        p.addCurve(to: pt(26.0, 37.0), control1: pt(5.0, 42.0), control2: pt(15.0, 35.0))
        p.addCurve(to: pt(39.0, 53.0), control1: pt(35.0, 38.0), control2: pt(40.0, 45.0))
        p.addCurve(to: pt(20.0, 66.0), control1: pt(38.0, 62.0), control2: pt(30.0, 67.0))
        p.addCurve(to: pt(6.0, 52.0), control1: pt(11.0, 65.0), control2: pt(7.0, 60.0))
        p.closeSubpath()
        return p
    }

    private static func path_spike() -> Path {
        var p = Path()
        p.move(to: pt(8.0, 44.0))
        p.addCurve(to: pt(19.0, 27.0), control1: pt(5.0, 35.0), control2: pt(11.0, 28.0))
        p.addCurve(to: pt(15.0, 43.0), control1: pt(15.0, 33.0), control2: pt(14.0, 38.0))
        p.closeSubpath()
        return p
    }

    private static func path_head() -> Path {
        var p = Path()
        p.move(to: pt(6.0, 31.0))
        p.addCurve(to: pt(27.0, 17.0), control1: pt(10.0, 25.0), control2: pt(18.0, 21.0))
        p.addCurve(to: pt(68.0, 11.0), control1: pt(38.0, 9.0), control2: pt(56.0, 6.0))
        p.addCurve(to: pt(80.0, 33.0), control1: pt(78.0, 15.0), control2: pt(82.0, 24.0))
        p.addCurve(to: pt(62.0, 50.0), control1: pt(78.0, 42.0), control2: pt(72.0, 48.0))
        p.addCurve(to: pt(27.0, 47.0), control1: pt(50.0, 53.0), control2: pt(36.0, 52.0))
        p.addCurve(to: pt(6.0, 31.0), control1: pt(18.0, 43.0), control2: pt(8.0, 38.0))
        p.closeSubpath()
        return p
    }

    private static func path_maw() -> Path {
        var p = Path()
        p.move(to: pt(6.0, 32.0))
        p.addCurve(to: pt(40.0, 49.0), control1: pt(13.0, 41.0), control2: pt(26.0, 48.0))
        p.addCurve(to: pt(20.0, 49.0), control1: pt(37.0, 53.0), control2: pt(27.0, 53.0))
        p.addCurve(to: pt(6.0, 32.0), control1: pt(12.0, 45.0), control2: pt(6.0, 38.0))
        p.closeSubpath()
        return p
    }

    private static func path_teeth() -> Path {
        var p = Path()
        p.move(to: pt(8.0, 34.0))
        p.addLine(to: pt(14.0, 43.0))
        p.addLine(to: pt(18.0, 37.0))
        p.addLine(to: pt(26.0, 47.0))
        p.addLine(to: pt(30.0, 40.0))
        p.addLine(to: pt(37.0, 48.0))
        p.addLine(to: pt(40.0, 43.0))
        p.addCurve(to: pt(8.0, 34.0), control1: pt(30.0, 44.0), control2: pt(16.0, 40.0))
        p.closeSubpath()
        return p
    }

    private static func path_earL() -> Path {
        var p = Path()
        p.move(to: pt(27.0, 18.0))
        p.addCurve(to: pt(38.0, 2.0), control1: pt(26.0, 9.0), control2: pt(31.0, 2.0))
        p.addCurve(to: pt(31.0, 18.0), control1: pt(38.0, 8.0), control2: pt(35.0, 14.0))
        p.closeSubpath()
        return p
    }

    private static func path_earR() -> Path {
        var p = Path()
        p.move(to: pt(54.0, 9.0))
        p.addCurve(to: pt(70.0, 3.0), control1: pt(57.0, 1.0), control2: pt(65.0, -1.0))
        p.addCurve(to: pt(57.0, 13.0), control1: pt(69.0, 9.0), control2: pt(63.0, 13.0))
        p.closeSubpath()
        return p
    }

    static func eyeNear() -> Path {
        var p = Path()
        p.move(to: pt(42.0, 26.0))
        p.addCurve(to: pt(61.0, 28.0), control1: pt(48.0, 23.0), control2: pt(57.0, 24.0))
        p.addCurve(to: pt(42.0, 30.0), control1: pt(57.0, 32.0), control2: pt(47.0, 33.0))
        p.closeSubpath()
        return p
    }

    static func eyeFar() -> Path {
        var p = Path()
        p.move(to: pt(26.0, 29.0))
        p.addCurve(to: pt(37.0, 30.0), control1: pt(29.0, 26.0), control2: pt(34.0, 27.0))
        p.addCurve(to: pt(26.0, 31.0), control1: pt(34.0, 32.0), control2: pt(29.0, 32.0))
        p.closeSubpath()
        return p
    }

    static func coreSeam() -> Path {
        var p = Path()
        p.move(to: pt(45.0, 55.0))
        p.addCurve(to: pt(48.0, 56.0), control1: pt(46.0, 54.0), control2: pt(48.0, 54.0))
        p.addLine(to: pt(49.0, 72.0))
        p.addCurve(to: pt(46.0, 72.0), control1: pt(49.0, 74.0), control2: pt(46.0, 74.0))
        p.closeSubpath()
        return p
    }

    static var pieces: [Piece] {
        [
        Piece(
            name: "sword",
            path: path_sword(),
            base: Color(red: 28 / 255, green: 31 / 255, blue: 38 / 255),
            top: Color(red: 62 / 255, green: 68 / 255, blue: 80 / 255),
            gloss: 0.1,
            glassVisible: true
        ),
        Piece(
            name: "fuller",
            path: path_fuller(),
            base: Color(red: 11 / 255, green: 12 / 255, blue: 16 / 255),
            top: Color(red: 21 / 255, green: 23 / 255, blue: 29 / 255),
            gloss: 0.0,
            glassVisible: false
        ),
        Piece(
            name: "edge",
            path: path_edge(),
            base: Color(red: 127 / 255, green: 135 / 255, blue: 151 / 255),
            top: Color(red: 200 / 255, green: 207 / 255, blue: 221 / 255),
            gloss: 0.0,
            glassVisible: false
        ),
        Piece(
            name: "hilt",
            path: path_hilt(),
            base: Color(red: 16 / 255, green: 18 / 255, blue: 24 / 255),
            top: Color(red: 42 / 255, green: 46 / 255, blue: 56 / 255),
            gloss: 0.0,
            glassVisible: true
        ),
        Piece(
            name: "cape",
            path: path_cape(),
            base: Color(red: 10 / 255, green: 11 / 255, blue: 15 / 255),
            top: Color(red: 26 / 255, green: 28 / 255, blue: 36 / 255),
            gloss: 0.0,
            glassVisible: true
        ),
        Piece(
            name: "legB",
            path: path_legB(),
            base: Color(red: 13 / 255, green: 15 / 255, blue: 20 / 255),
            top: Color(red: 29 / 255, green: 32 / 255, blue: 41 / 255),
            gloss: 0.0,
            glassVisible: true
        ),
        Piece(
            name: "footB",
            path: path_footB(),
            base: Color(red: 13 / 255, green: 15 / 255, blue: 20 / 255),
            top: Color(red: 29 / 255, green: 32 / 255, blue: 41 / 255),
            gloss: 0.0,
            glassVisible: false
        ),
        Piece(
            name: "legF",
            path: path_legF(),
            base: Color(red: 16 / 255, green: 18 / 255, blue: 24 / 255),
            top: Color(red: 38 / 255, green: 42 / 255, blue: 51 / 255),
            gloss: 0.1,
            glassVisible: true
        ),
        Piece(
            name: "footF",
            path: path_footF(),
            base: Color(red: 16 / 255, green: 18 / 255, blue: 24 / 255),
            top: Color(red: 38 / 255, green: 42 / 255, blue: 51 / 255),
            gloss: 0.1,
            glassVisible: true
        ),
        Piece(
            name: "torso",
            path: path_torso(),
            base: Color(red: 16 / 255, green: 18 / 255, blue: 24 / 255),
            top: Color(red: 38 / 255, green: 42 / 255, blue: 51 / 255),
            gloss: 0.14,
            glassVisible: true
        ),
        Piece(
            name: "belt",
            path: path_belt(),
            base: Color(red: 11 / 255, green: 12 / 255, blue: 16 / 255),
            top: Color(red: 28 / 255, green: 31 / 255, blue: 39 / 255),
            gloss: 0.0,
            glassVisible: false
        ),
        Piece(
            name: "arm",
            path: path_arm(),
            base: Color(red: 16 / 255, green: 18 / 255, blue: 24 / 255),
            top: Color(red: 38 / 255, green: 42 / 255, blue: 51 / 255),
            gloss: 0.1,
            glassVisible: true
        ),
        Piece(
            name: "paw",
            path: path_paw(),
            base: Color(red: 26 / 255, green: 29 / 255, blue: 36 / 255),
            top: Color(red: 58 / 255, green: 64 / 255, blue: 77 / 255),
            gloss: 0.12,
            glassVisible: true
        ),
        Piece(
            name: "claws",
            path: path_claws(),
            base: Color(red: 223 / 255, green: 229 / 255, blue: 238 / 255),
            top: Color(red: 255 / 255, green: 255 / 255, blue: 255 / 255),
            gloss: 0.0,
            glassVisible: false
        ),
        Piece(
            name: "pauldron",
            path: path_pauldron(),
            base: Color(red: 38 / 255, green: 42 / 255, blue: 51 / 255),
            top: Color(red: 89 / 255, green: 97 / 255, blue: 111 / 255),
            gloss: 0.22,
            glassVisible: true
        ),
        Piece(
            name: "spike",
            path: path_spike(),
            base: Color(red: 38 / 255, green: 42 / 255, blue: 51 / 255),
            top: Color(red: 89 / 255, green: 97 / 255, blue: 111 / 255),
            gloss: 0.0,
            glassVisible: false
        ),
        Piece(
            name: "head",
            path: path_head(),
            base: Color(red: 38 / 255, green: 42 / 255, blue: 51 / 255),
            top: Color(red: 89 / 255, green: 97 / 255, blue: 111 / 255),
            gloss: 0.2,
            glassVisible: true
        ),
        Piece(
            name: "maw",
            path: path_maw(),
            base: Color(red: 5 / 255, green: 6 / 255, blue: 9 / 255),
            top: Color(red: 13 / 255, green: 15 / 255, blue: 20 / 255),
            gloss: 0.0,
            glassVisible: false
        ),
        Piece(
            name: "teeth",
            path: path_teeth(),
            base: Color(red: 205 / 255, green: 211 / 255, blue: 222 / 255),
            top: Color(red: 255 / 255, green: 255 / 255, blue: 255 / 255),
            gloss: 0.0,
            glassVisible: false
        ),
        Piece(
            name: "earL",
            path: path_earL(),
            base: Color(red: 38 / 255, green: 42 / 255, blue: 51 / 255),
            top: Color(red: 89 / 255, green: 97 / 255, blue: 111 / 255),
            gloss: 0.0,
            glassVisible: true
        ),
        Piece(
            name: "earR",
            path: path_earR(),
            base: Color(red: 25 / 255, green: 28 / 255, blue: 35 / 255),
            top: Color(red: 38 / 255, green: 42 / 255, blue: 51 / 255),
            gloss: 0.0,
            glassVisible: true
        ),
        ]
    }
}
