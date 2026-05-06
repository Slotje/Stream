import SwiftUI

struct FeedView: View {
    @EnvironmentObject private var feedService: FeedService

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 16) {
                    if feedService.posts.isEmpty && !feedService.isLoading {
                        emptyState
                    } else {
                        ForEach(feedService.posts) { post in
                            PostCardView(post: post)
                        }
                    }
                }
                .padding(16)
            }
            .background(GuinnessTheme.stoutBlack.ignoresSafeArea())
            .navigationTitle("Feed")
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "house")
                .font(.system(size: 40))
                .foregroundStyle(GuinnessTheme.guinnessGold)
            Text("Nog niks in de feed")
                .font(.headline)
                .foregroundStyle(GuinnessTheme.creamFoam)
            Text("Post je eerste Split of voeg vrienden toe via het Profiel-tabblad.")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 80)
    }
}
