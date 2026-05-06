import SwiftUI

struct RootView: View {
    @EnvironmentObject private var auth: AuthService
    @EnvironmentObject private var userService: UserService
    @EnvironmentObject private var friendsService: FriendsService
    @AppStorage("didOnboard") private var didOnboard = false

    var body: some View {
        ZStack {
            GuinnessTheme.stoutBlack.ignoresSafeArea()
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        if !didOnboard {
            OnboardingView(onFinish: { didOnboard = true })
        } else if auth.firebaseUser == nil {
            SignInView()
        } else if userService.profile == nil {
            PickUsernameView()
                .task { startObserving() }
        } else {
            MainTabsView()
                .task { startObserving() }
        }
    }

    private func startObserving() {
        guard let uid = auth.firebaseUser?.uid else { return }
        userService.observeProfile(uid: uid)
        friendsService.start(uid: uid)
    }
}
