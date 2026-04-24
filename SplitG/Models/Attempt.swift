import Foundation
import SwiftData

@Model
final class Attempt {
    @Attribute(.unique) var id: UUID
    var createdAt: Date
    var score: Int
    var label: String
    var splitRatio: Double
    var confidence: Double
    var imageFileName: String
    var postId: String?

    init(
        id: UUID = UUID(),
        createdAt: Date = .now,
        score: Int,
        label: String,
        splitRatio: Double,
        confidence: Double,
        imageFileName: String,
        postId: String? = nil
    ) {
        self.id = id
        self.createdAt = createdAt
        self.score = score
        self.label = label
        self.splitRatio = splitRatio
        self.confidence = confidence
        self.imageFileName = imageFileName
        self.postId = postId
    }
}
