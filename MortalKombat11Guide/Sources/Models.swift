import Foundation

// MARK: - Data model

struct GameData: Codable {
    let game: String
    let generatedAt: String?
    let characters: [Fighter]
}

struct Fighter: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let image: String?
    let combos: [Combo]
    let fatalities: [Fatality]
}

struct Combo: Codable, Hashable, Identifiable {
    let name: String
    let sequence: String
    let buttons: Int
    let difficulty: String

    var id: String { name + "|" + sequence }

    var difficultyRank: Int {
        switch difficulty.lowercased() {
        case "easy": return 0
        case "medium": return 1
        case "hard": return 2
        default: return 1
        }
    }

    var difficultyTitle: String {
        switch difficulty.lowercased() {
        case "easy": return "Лёгкое"
        case "medium": return "Среднее"
        case "hard": return "Сложное"
        default: return difficulty
        }
    }
}

struct Fatality: Codable, Hashable, Identifiable {
    let name: String
    let position: String
    let sequence: String
    let tokens: [String]
    let type: String

    var id: String { name + "|" + sequence }

    var isStage: Bool { type == "stage" }

    var positionTitle: String {
        switch position.lowercased() {
        case "close", "klose": return "Вплотную"
        case "mid": return "Средняя дистанция"
        case "far": return "Издалека"
        case "anywhere": return "Любая дистанция"
        default: return position
        }
    }
}

// MARK: - Data store

final class DataStore: ObservableObject {
    static let shared = DataStore()

    @Published private(set) var characters: [Fighter] = []
    @Published private(set) var loadError: String?

    private init() {
        load()
    }

    private func load() {
        guard let url = Bundle.main.url(forResource: "characters", withExtension: "json") else {
            loadError = "Не найден файл characters.json"
            return
        }
        do {
            let data = try Data(contentsOf: url)
            let decoded = try JSONDecoder().decode(GameData.self, from: data)
            characters = decoded.characters
        } catch {
            loadError = "Ошибка загрузки данных: \(error.localizedDescription)"
        }
    }
}

enum ControllerPlatform: String, CaseIterable, Identifiable {
    case xbox
    case playStation

    var id: String { rawValue }

    var title: String {
        switch self {
        case .xbox: return "Xbox"
        case .playStation: return "PlayStation"
        }
    }

    func buttonLabel(for notation: String) -> String {
        switch self {
        case .xbox:
            switch notation {
            case "1": return "X"
            case "2": return "Y"
            case "3": return "A"
            case "4": return "B"
            default: return notation
            }
        case .playStation:
            switch notation {
            case "1": return "□"
            case "2": return "△"
            case "3": return "×"
            case "4": return "○"
            default: return notation
            }
        }
    }
}

enum InputNotation {
    static func display(_ sequence: String, for platform: ControllerPlatform) -> String {
        var result = sequence
        for (word, arrow) in [("Right", "→"), ("Left", "←"), ("Up", "↑"), ("Down", "↓")] {
            result = result.replacingOccurrences(of: word, with: arrow, options: .caseInsensitive)
        }
        for number in ["1", "2", "3", "4"] {
            let pattern = "(?<![0-9])\\(number)(?![0-9])"
            result = result.replacingOccurrences(
                of: pattern,
                with: platform.buttonLabel(for: number),
                options: .regularExpression
            )
        }
        return result
    }
}
