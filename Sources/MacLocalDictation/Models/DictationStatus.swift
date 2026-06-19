import SwiftUI

enum DictationStatus: Equatable {
    case idle
    case recording
    case transcribing
    case unavailable

    var title: String {
        switch self {
        case .idle:
            "Готово к диктовке"
        case .recording:
            "Идёт запись"
        case .transcribing:
            "Распознаю речь"
        case .unavailable:
            "Движок не запущен"
        }
    }

    var detail: String {
        switch self {
        case .idle:
            "Нажмите кнопку или используйте ⌘⌃⌥D"
        case .recording:
            "Говорите — повторное нажатие завершит запись"
        case .transcribing:
            "Текст появится в активном поле"
        case .unavailable:
            "Приложение попробует запустить движок снова"
        }
    }

    var color: Color {
        switch self {
        case .idle:
            .mint
        case .recording:
            .red
        case .transcribing:
            .yellow
        case .unavailable:
            .secondary
        }
    }

    var symbol: String {
        switch self {
        case .idle:
            "mic.fill"
        case .recording:
            "waveform"
        case .transcribing:
            "ellipsis"
        case .unavailable:
            "exclamationmark"
        }
    }
}
