import SwiftUI
import SwiftData
import FirebaseCore

@main
struct SplitGApp: App {
    @StateObject private var auth = AuthService()
    @StateObject private var userService = UserService()
    @StateObject private var friendsService = FriendsService()
    @StateObject private var feedService = FeedService()
    @StateObject private var postService = PostService()

    init() {
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(auth)
                .environmentObject(userService)
                .environmentObject(friendsService)
                .environmentObject(feedService)
                .environmentObject(postService)
                .preferredColorScheme(.dark)
                .tint(GuinnessTheme.guinnessGold)
        }
        .modelContainer(for: Attempt.self)
    }
}
