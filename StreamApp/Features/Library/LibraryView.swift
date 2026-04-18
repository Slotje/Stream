import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var auth: AuthStore

    @State private var views: [BaseItem] = []
    @State private var selectedViewId: String?
    @State private var items: [BaseItem] = []
    @State private var isLoading = true
    @State private var error: String?

    private var client: JellyfinClient? {
        guard let session = auth.session else { return nil }
        return JellyfinClient(
            serverURL: session.serverURL,
            token: session.accessToken,
            userId: session.userId
        )
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(selectedTitle)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        CastButton().frame(width: 28, height: 28)
                    }
                    ToolbarItem(placement: .topBarLeading) {
                        Menu {
                            ForEach(views) { view in
                                Button(view.name) {
                                    selectedViewId = view.id
                                    Task { await loadItems() }
                                }
                            }
                            Divider()
                            Button("Uitloggen", role: .destructive) { auth.signOut() }
                        } label: {
                            Image(systemName: "line.3.horizontal")
                        }
                    }
                }
                .safeAreaInset(edge: .bottom) {
                    MiniController()
                        .frame(height: 72)
                }
                .task { await bootstrap() }
                .refreshable { await loadItems() }
        }
    }

    private var selectedTitle: String {
        views.first(where: { $0.id == selectedViewId })?.name ?? "Bibliotheek"
    }

    @ViewBuilder private var content: some View {
        if isLoading && items.isEmpty {
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let error {
            VStack(spacing: 12) {
                Text(error).foregroundStyle(.red)
                Button("Opnieuw proberen") { Task { await loadItems() } }
            }
            .padding()
        } else {
            PosterGrid(items: items, client: client)
        }
    }

    @MainActor
    private func bootstrap() async {
        guard views.isEmpty, let client else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await client.userViews()
            views = result.items.filter {
                // Movies & TV-series collections
                ["movies", "tvshows"].contains(($0.type ?? "").lowercased())
                    || $0.type == "CollectionFolder"
            }
            if selectedViewId == nil { selectedViewId = views.first?.id }
            await loadItems()
        } catch {
            self.error = error.localizedDescription
        }
    }

    @MainActor
    private func loadItems() async {
        guard let client else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await client.items(parentId: selectedViewId)
            items = result.items
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }
}

// MARK: - PosterGrid

private struct PosterGrid: View {
    let items: [BaseItem]
    let client: JellyfinClient?

    private let columns = [GridItem(.adaptive(minimum: 120), spacing: 12)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(items) { item in
                    NavigationLink(value: item) {
                        PosterCell(item: item, client: client)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
        }
        .navigationDestination(for: BaseItem.self) { item in
            DetailView(item: item)
        }
    }
}

private struct PosterCell: View {
    let item: BaseItem
    let client: JellyfinClient?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            AsyncImage(url: client?.imageURL(itemId: item.id, tag: item.primaryImageTag)) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().aspectRatio(2/3, contentMode: .fill)
                case .empty:
                    Rectangle().fill(.quaternary).aspectRatio(2/3, contentMode: .fit)
                        .overlay(ProgressView())
                case .failure:
                    Rectangle().fill(.quaternary).aspectRatio(2/3, contentMode: .fit)
                        .overlay(Image(systemName: "film").foregroundStyle(.secondary))
                @unknown default:
                    Rectangle().fill(.quaternary).aspectRatio(2/3, contentMode: .fit)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            Text(item.name)
                .font(.footnote)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            if let year = item.productionYear {
                Text(String(year))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
