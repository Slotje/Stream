import SwiftUI
import GoogleCast

struct DetailView: View {
    @EnvironmentObject private var auth: AuthStore
    @EnvironmentObject private var cast: CastManager

    let item: BaseItem

    @State private var seasons: [BaseItem] = []
    @State private var episodesBySeason: [String: [BaseItem]] = [:]
    @State private var expandedSeasonId: String?
    @State private var error: String?
    @State private var useTranscoding = false
    @State private var showCastAlert = false

    private var client: JellyfinClient? {
        guard let session = auth.session else { return nil }
        return JellyfinClient(
            serverURL: session.serverURL,
            token: session.accessToken,
            userId: session.userId
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                if item.type == "Series" {
                    seasonsSection
                } else {
                    playSection(for: item)
                }
                if let overview = item.overview, !overview.isEmpty {
                    Text(overview)
                        .font(.body)
                }
                Toggle("Forceer transcoding (H.264/AAC)", isOn: $useTranscoding)
                    .font(.footnote)
            }
            .padding()
        }
        .navigationTitle(item.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                CastButton().frame(width: 28, height: 28)
            }
        }
        .task {
            if item.type == "Series" { await loadSeasons() }
        }
        .alert("Geen Chromecast verbonden", isPresented: $showCastAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Tik eerst op de Cast-knop in de balk en kies een apparaat.")
        }
    }

    // MARK: - Subviews

    private var header: some View {
        HStack(alignment: .top, spacing: 16) {
            AsyncImage(url: client?.imageURL(itemId: item.id, tag: item.primaryImageTag, maxWidth: 500)) { phase in
                if let img = phase.image {
                    img.resizable().aspectRatio(2/3, contentMode: .fit)
                } else {
                    Rectangle().fill(.quaternary).aspectRatio(2/3, contentMode: .fit)
                }
            }
            .frame(width: 160)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 8) {
                Text(item.name).font(.title2).bold()
                if let year = item.productionYear {
                    Text(String(year)).foregroundStyle(.secondary)
                }
                if let runtime = item.runtimeSeconds {
                    Text(runtimeText(runtime)).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private func playSection(for episode: BaseItem) -> some View {
        Button {
            play(item: episode)
        } label: {
            Label(cast.isConnected ? "Cast naar \(cast.deviceName ?? "Chromecast")" : "Cast", systemImage: "play.rectangle.fill")
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
        }
        .buttonStyle(.borderedProminent)
    }

    @ViewBuilder
    private var seasonsSection: some View {
        if seasons.isEmpty {
            ProgressView()
        } else {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(seasons) { season in
                    DisclosureGroup(
                        isExpanded: Binding(
                            get: { expandedSeasonId == season.id },
                            set: { open in
                                expandedSeasonId = open ? season.id : nil
                                if open { Task { await loadEpisodes(seasonId: season.id) } }
                            }
                        )
                    ) {
                        if let episodes = episodesBySeason[season.id] {
                            ForEach(episodes) { episode in
                                EpisodeRow(episode: episode) { play(item: episode) }
                            }
                        } else {
                            HStack { Spacer(); ProgressView(); Spacer() }
                                .padding(.vertical, 8)
                        }
                    } label: {
                        Text(season.name).font(.headline)
                    }
                }
            }
        }
    }

    // MARK: - Data

    @MainActor
    private func loadSeasons() async {
        guard let client else { return }
        do {
            let result = try await client.seasons(seriesId: item.id)
            seasons = result.items
            if let first = seasons.first {
                expandedSeasonId = first.id
                await loadEpisodes(seasonId: first.id)
            }
        } catch {
            self.error = error.localizedDescription
        }
    }

    @MainActor
    private func loadEpisodes(seasonId: String) async {
        guard episodesBySeason[seasonId] == nil, let client else { return }
        do {
            let result = try await client.episodes(seriesId: item.id, seasonId: seasonId)
            episodesBySeason[seasonId] = result.items
        } catch {
            self.error = error.localizedDescription
        }
    }

    // MARK: - Cast actie

    private func play(item: BaseItem) {
        guard cast.isConnected, let client else {
            showCastAlert = true
            return
        }

        let url: URL?
        let mime: String
        if useTranscoding {
            url = client.hlsMasterURL(itemId: item.id)
            mime = "application/x-mpegURL"
        } else {
            url = client.directStreamURL(itemId: item.id)
            mime = "video/mp4"
        }
        guard let url else { return }

        let subtitle: String? = {
            if let series = item.seriesName,
               let season = item.parentIndexNumber,
               let ep = item.indexNumber {
                return "\(series) · S\(season)·E\(ep)"
            }
            return item.productionYear.map { String($0) }
        }()

        cast.load(
            url: url,
            title: item.name,
            subtitle: subtitle,
            posterURL: client.imageURL(itemId: item.id, tag: item.primaryImageTag, maxWidth: 600),
            contentType: mime
        )
        ExpandedControllerLauncher.show()
    }

    private func runtimeText(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = (Int(seconds) % 3600) / 60
        return hours > 0 ? "\(hours)u \(minutes)m" : "\(minutes)m"
    }
}

private struct EpisodeRow: View {
    let episode: BaseItem
    var onPlay: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(episodeTitle).font(.subheadline).bold()
                if let overview = episode.overview, !overview.isEmpty {
                    Text(overview).font(.caption).foregroundStyle(.secondary).lineLimit(3)
                }
            }
            Spacer(minLength: 0)
            Button(action: onPlay) {
                Image(systemName: "play.circle.fill").font(.title2)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }

    private var episodeTitle: String {
        if let index = episode.indexNumber {
            return "\(index). \(episode.name)"
        }
        return episode.name
    }
}
