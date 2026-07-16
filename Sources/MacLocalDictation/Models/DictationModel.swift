import Foundation

enum DictationModel: String, CaseIterable, Identifiable {
    case tiny = "mlx-community/whisper-tiny-mlx"
    case base = "mlx-community/whisper-base-mlx"
    case small = "mlx-community/whisper-small-mlx"
    case medium = "mlx-community/whisper-medium-mlx"
    case largeV3 = "mlx-community/whisper-large-v3-mlx"

    static let defaultModel: Self = .small
    static let configURL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/MacLocalDictation/model.txt")

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tiny: "Tiny — максимум скорости"
        case .base: "Base — очень быстро"
        case .small: "Small — рекомендовано для MacBook Air"
        case .medium: "Medium — выше точность"
        case .largeV3: "Large v3 — максимум точности"
        }
    }

    var detail: String {
        switch self {
        case .tiny: "Для коротких команд; возможны заметные ошибки."
        case .base: "Лёгкий вариант для обычной диктовки."
        case .small: "Хороший баланс скорости и русского языка на M1 и новее."
        case .medium: "Точнее, но ощутимо тяжелее для Air."
        case .largeV3: "Прежняя модель; лучше для сложной речи, но самая медленная."
        }
    }

    static func saved() -> Self {
        guard
            let rawValue = try? String(contentsOf: configURL, encoding: .utf8)
                .trimmingCharacters(in: .whitespacesAndNewlines),
            let model = Self(rawValue: rawValue)
        else {
            return defaultModel
        }
        return model
    }

    func save() throws {
        try FileManager.default.createDirectory(
            at: Self.configURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try rawValue.write(to: Self.configURL, atomically: true, encoding: .utf8)
    }
}
