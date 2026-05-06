import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseFirestoreSwift

@MainActor
final class FeedService: ObservableObject {
    @Published private(set) var posts: [Post] = []
    @Published private(set) var isLoading = false

    private let db = Firestore.firestore()
    private var listener: ListenerRegistration?

    /// Visible uids = me + accepted friends. Firestore `in` query limit is 30.
    func start(visibleUids: [String]) {
        listener?.remove()
        let uids = Array(visibleUids.prefix(30))
        guard !uids.isEmpty else {
            posts = []
            return
        }
        isLoading = true
        listener = db.collection("posts")
            .whereField("uid", in: uids)
            .order(by: "createdAt", descending: true)
            .limit(to: 100)
            .addSnapshotListener { [weak self] snap, _ in
                guard let self else { return }
                let items: [Post] = snap?.documents.compactMap { try? $0.data(as: Post.self) } ?? []
                Task { @MainActor in
                    self.posts = items
                    self.isLoading = false
                }
            }
    }

    func stop() {
        listener?.remove()
        listener = nil
        posts = []
    }
}
