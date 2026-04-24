import Foundation

struct SplitScore: Equatable {
    let value: Int          // 1...10
    let label: String
    let splitRatio: Double  // 0.0 = top of G, 1.0 = bottom
    let confidence: Double  // 0.0...1.0
}

enum ScoreCalculator {
    static func score(splitRatio: Double, confidence: Double) -> SplitScore {
        guard confidence >= 0.35 else {
            return SplitScore(value: 1, label: "Splash", splitRatio: splitRatio, confidence: confidence)
        }
        let clamped = min(max(splitRatio, 0), 1)
        let distance = abs(clamped - 0.5)
        let raw = 10.0 - distance * 20.0
        let rounded = Int(raw.rounded())
        let value = min(10, max(1, rounded))
        return SplitScore(value: value, label: label(for: value), splitRatio: clamped, confidence: confidence)
    }

    static func label(for value: Int) -> String {
        switch value {
        case 10:     return "Legendary Split"
        case 8...9:  return "Perfect Split"
        case 5...7:  return "Close"
        case 2...4:  return "Missed"
        default:     return "Splash"
        }
    }
}
