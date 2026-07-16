import Foundation

/// Доступные пэты плавающей кнопки.
enum PetKind: String, CaseIterable, Identifiable {
    case knight
    case buddy

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .knight:
            "Рыцарь"
        case .buddy:
            "Кудряш"
        }
    }
}
