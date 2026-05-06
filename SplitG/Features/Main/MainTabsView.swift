import SwiftUI

struct MainTabsView: View {
    @EnvironmentObject private var auth: AuthService
    @EnvironmentObject private var friendsService: FriendsService
    @EnvironmentObject private var feedService: FeedService

    var body: some View {
        TabView {
            CameraScreen()
                .tabItem { Label("Capture", systemImage: "camera") }

            FeedView()
                .tabItem { Label("Feed", systemImage: "house") }

            ProfileView()
                .tabItem { Label("Profiel", systemImage: "person.crop.circle") }
        }
        .onAppear { restartFeed() }
        .onChange(of: friendsService.accepted) { _, _ in restartFeed() }
    }

    private func restartFeed() {
        guard let uid = auth.firebaseUser?.uid else { return }
        let friendIds = friendsService.accepted.map { $0.id }
        feedService.start(visibleUids: [uid] + friendIds)
    }
}
