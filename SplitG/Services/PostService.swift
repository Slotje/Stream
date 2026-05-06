import Foundation
import UIKit
import FirebaseAuth
import FirebaseFirestore
import FirebaseFirestoreSwift
import FirebaseStorage

enum PostServiceError: Error, LocalizedError {
    case notAuthenticated
    case encodingFailed

    var errorDescription: String? {
        switch self {
        case .notAuthenticated: return "Je bent niet ingelogd."
        case .encodingFailed:   return "Foto kon niet worden gecodeerd."
        }
    }
}

@MainActor
final class PostService: ObservableObject {
    private let db = Firestore.firestore()
    private let storage = Storage.storage()

    /// Upload photo to Storage and write Firestore doc. Returns the created post id.
    @discardableResult
    func createPost(image: UIImage, score: Int, splitRatio: Double, caption: String?) async throws -> String {
        guard let me = Auth.auth().currentUser else { throw PostServiceError.notAuthenticated }
        guard let data = image.jpegData(compressionQuality: 0.85) else { throw PostServiceError.encodingFailed }

        let postId = UUID().uuidString
        let storageRef = storage.reference().child("posts/\(me.uid)/\(postId).jpg")
        let meta = StorageMetadata()
        meta.contentType = "image/jpeg"
        _ = try await storageRef.putDataAsync(data, metadata: meta)
        let downloadURL = try await storageRef.downloadURL()

        let profile = try await db.collection("users").document(me.uid).getDocument()
        let username = profile.get("username") as? String ?? ""
        let displayName = profile.get("displayName") as? String ?? ""

        let postRef = db.collection("posts").document(postId)
        try await postRef.setData([
            "id": postId,
            "uid": me.uid,
            "username": username,
            "displayName": displayName,
            "score": score,
            "splitRatio": splitRatio,
            "imageURL": downloadURL.absoluteString,
            "caption": caption ?? "",
            "createdAt": FieldValue.serverTimestamp()
        ])

        // Update aggregate stats (non-transactional: good enough for v1).
        let userRef = db.collection("users").document(me.uid)
        try? await userRef.updateData([
            "postCount": FieldValue.increment(Int64(1))
        ])

        return postId
    }
}
