import SwiftUI
import SwiftData

struct ProfileView: View {
    @EnvironmentObject private var auth: AuthService
    @EnvironmentObject private var userService: UserService
    @EnvironmentObject private var friendsService: FriendsService

    @Query(sort: \Attempt.createdAt, order: .reverse) private var attempts: [Attempt]

    var body: some View {
        NavigationStack {
            List {
                if let profile = userService.profile {
                    Section {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(profile.displayName).font(.headline)
                                Text("@\(profile.username)").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing) {
                                Text("\(attempts.count)").font(.title3.bold())
                                Text("pogingen").font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                Section("Vrienden") {
                    NavigationLink {
                        FriendSearchView()
                    } label: {
                        Label("Vrienden zoeken", systemImage: "magnifyingglass")
                    }

                    NavigationLink {
                        FriendsView()
                    } label: {
                        HStack {
                            Label("Jouw vrienden", systemImage: "person.2")
                            Spacer()
                            if !friendsService.incomingRequests.isEmpty {
                                Text("\(friendsService.incomingRequests.count)")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 8).padding(.vertical, 2)
                                    .background(.red, in: Capsule())
                                    .foregroundStyle(.white)
                            }
                            Text("\(friendsService.accepted.count)").foregroundStyle(.secondary)
                        }
                    }
                }

                Section("Historie") {
                    if attempts.isEmpty {
                        Text("Nog geen pogingen. Ga naar Capture en probeer de eerste.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(attempts) { attempt in
                            AttemptRow(attempt: attempt)
                        }
                    }
                }

                Section {
                    Button("Uitloggen", role: .destructive) {
                        friendsService.stop()
                        userService.stop()
                        auth.signOut()
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(GuinnessTheme.stoutBlack.ignoresSafeArea())
            .navigationTitle("Profiel")
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }
}

private struct AttemptRow: View {
    let attempt: Attempt

    var body: some View {
        HStack(spacing: 12) {
            if let img = ImageStore.load(fileName: attempt.imageFileName) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(.white.opacity(0.1))
                    .frame(width: 56, height: 56)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(attempt.label).font(.headline)
                Text(attempt.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(attempt.score)/10")
                .font(.title3.bold())
                .foregroundStyle(GuinnessTheme.scoreColor(attempt.score))
            if attempt.postId != nil {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
        }
    }
}
