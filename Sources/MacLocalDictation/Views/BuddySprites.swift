import AppKit
import SwiftUI

// Спрайты Кудряша — кадры 1:1 из утверждённых листов B/C/D
// (design/pet-concepts/2026-07-14/designer-handoff), вырезанные
// скриптом extract-sprites.py. Каждому состоянию — свой референс.
enum BuddySpriteKind: String, CaseIterable {
    case front
    case fly
    case hangArm = "hang-arm"
    case hangLeg = "hang-leg"
    case tumble
    case impact
    case cling
    case glide
    case dizzy
    case typeReady = "type-ready"
    case typePress = "type-press"
    case typeMaterialize = "type-materialize"
    case typeDissolve = "type-dissolve"
}

/// Покадровые переходы с листов E (design/pet-concepts/2026-07-15).
enum BuddySeq: String {
    case throwArc = "e1"   // стойка → полёт (родное направление — вправо)
    case landing = "e2"    // полёт → squash → стойка (родное — влево)
    case typing = "e3"     // 1–12 вход в печать, 13–24 выход
    case recover = "e4"    // оглушён → стойка
    case grab = "e5"       // 1–12 вис за руку, 13–24 вис за ногу
    case wall = "e6"       // удар о стену → цепляние → толчок (стена справа в кадре)
    case listenIn = "e7i"  // стойка → чашка наушника к уху
    case listenLoop = "e7l" // цикл «слушает» (замкнутый)
    case listenOut = "e7o" // чашка возвращается на шею → стойка
}

struct BuddySprite {
    let image: Image
    let nsImage: NSImage
    /// Размер в арт-координатах (viewBox 110×140).
    let artSize: CGSize
    /// Точка подвеса в арт-координатах относительно левого верхнего угла
    /// спрайта (для поз виса — верх кисти/ботинка).
    let hangPoint: CGPoint?
}

@MainActor
enum BuddySprites {
    /// Пикселей на арт-единицу: рост персонажа на листе B — 609 px,
    /// в арт-координатах — 132.6 единицы (y 2…134.6).
    private static let pxPerUnit: CGFloat = 609.0 / 132.6

    /// Пиксельные размеры спрайтов (из extract-sprites.py), точки подвеса
    /// и поправка масштаба: на листах C и D персонаж нарисован мельче,
    /// чем на листе B (замерено по стоячему кадру D: 476 px против 609 px).
    private static let pixelInfo: [BuddySpriteKind: (w: CGFloat, h: CGFloat, hangX: CGFloat?, fix: CGFloat)] = [
        .front: (256, 609, nil, 1.0),
        .fly: (399, 270, nil, 1.335),
        .hangArm: (376, 383, 186, 1.335),
        .hangLeg: (230, 406, 85, 1.6),
        .tumble: (296, 262, nil, 1.335),
        .impact: (233, 363, nil, 1.335),
        .cling: (204, 396, nil, 1.335),
        .glide: (439, 300, nil, 1.335),
        .dizzy: (366, 332, nil, 1.335),
        .typeReady: (290, 428, nil, 1.28),
        .typePress: (297, 442, nil, 1.28),
        .typeMaterialize: (246, 428, nil, 1.28),
        .typeDissolve: (277, 442, nil, 1.28),
    ]

    private static var cache: [BuddySpriteKind: BuddySprite] = [:]

    static func sprite(_ kind: BuddySpriteKind) -> BuddySprite? {
        if let hit = cache[kind] {
            return hit
        }
        guard
            let info = pixelInfo[kind],
            let url = spriteURL(named: kind.rawValue),
            let ns = NSImage(contentsOf: url)
        else {
            return nil
        }
        let unit = pxPerUnit / info.fix
        let sprite = BuddySprite(
            image: Image(nsImage: ns),
            nsImage: ns,
            artSize: CGSize(width: info.w / unit, height: info.h / unit),
            hangPoint: info.hangX.map { CGPoint(x: $0 / unit, y: 0) }
        )
        cache[kind] = sprite
        return sprite
    }

    private static func spriteURL(named name: String) -> URL? {
        if let url = Bundle.module.url(
            forResource: name, withExtension: "png", subdirectory: "BuddySprites"
        ) {
            return url
        }
        // dev-фолбэк: запуск из репозитория без собранного бандла
        let repo = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Resources/BuddySprites/\(name).png")
        return FileManager.default.fileExists(atPath: repo.path) ? repo : nil
    }

    /// Прямоугольник фронтального спрайта в арт-координатах:
    /// персонаж по центру, ступни на y = 134.6. Считается из констант
    /// пиксельных размеров, поэтому доступен вне главного актора.
    nonisolated static let frontArtRect: CGRect = {
        let scale = 609.0 / 132.6
        let w = 256.0 / scale
        return CGRect(x: 55 - w / 2, y: 2.0, width: w, height: 132.6)
    }()

    // MARK: - Покадровые переходы (листы E, 12 fps)

    /// Поправка масштаба листа: рост стоячего кадра приводится к 609 px листа B.
    private static let seqInfo: [BuddySeq: (count: Int, fix: CGFloat)] = [
        .throwArc: (16, 2.207),
        .landing: (16, 2.144),
        .typing: (24, 2.581),
        .recover: (12, 1.958),
        .grab: (24, 2.806),
        .wall: (16, 2.207),
        .listenIn: (12, 1.696),
        .listenLoop: (8, 1.562),
        .listenOut: (8, 1.715),
    ]

    private static var seqCache: [BuddySeq: [BuddySprite]] = [:]

    static func frames(_ seq: BuddySeq) -> [BuddySprite] {
        if let hit = seqCache[seq] {
            return hit
        }
        guard let info = seqInfo[seq] else {
            return []
        }
        let unit = pxPerUnit / info.fix
        var out: [BuddySprite] = []
        for i in 1...info.count {
            let name = String(format: "%@-%02d", seq.rawValue, i)
            guard let url = spriteURL(named: name), let ns = NSImage(contentsOf: url) else {
                continue
            }
            out.append(BuddySprite(
                image: Image(nsImage: ns),
                nsImage: ns,
                artSize: CGSize(width: ns.size.width / unit, height: ns.size.height / unit),
                hangPoint: nil
            ))
        }
        seqCache[seq] = out
        return out
    }
}
