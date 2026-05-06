import SwiftUI

enum GuinnessTheme {
    static let stoutBlack  = Color(red: 0.06, green: 0.05, blue: 0.04)
    static let creamFoam   = Color(red: 0.96, green: 0.93, blue: 0.85)
    static let guinnessGold = Color(red: 0.78, green: 0.63, blue: 0.29)
    static let rubyStout   = Color(red: 0.22, green: 0.05, blue: 0.02)

    static func scoreColor(_ score: Int) -> Color {
        switch score {
        case 10:       return guinnessGold
        case 8...9:    return .green
        case 5...7:    return .yellow
        case 2...4:    return .orange
        default:       return .red
        }
    }
}
