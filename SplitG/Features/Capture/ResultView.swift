import SwiftUI
import SwiftData

struct ResultView: View {
    let context: ResultContext
    let onDismiss: () -> Void

    @EnvironmentObject private var postService: PostService
    @Environment(\.modelContext) private var modelContext

    @State private var caption = ""
    @State private var isPosting = false
    @State private var postError: String?
    @State private var posted = false

    var body: some View {
        ZStack {
            GuinnessTheme.stoutBlack.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    header
                    scoreCard
                    if !context.persisted {
                        Label("Kon niet opslaan — probeer opnieuw.", systemImage: "exclamationmark.triangle")
                            .font(.footnote)
                            .foregroundStyle(.orange)
                    }
                    captionField
                    actions
                }
                .padding(20)
            }
        }
        .overlay(alignment: .topLeading) {
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.title3.weight(.semibold))
                    .padding(10)
                    .background(.black.opacity(0.5), in: Circle())
                    .foregroundStyle(.white)
            }
            .padding(16)
        }
    }

    private var header: some View {
        Image(uiImage: context.photo)
            .resizable()
            .scaledToFit()
            .frame(maxHeight: 360)
            .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var scoreCard: some View {
        VStack(spacing: 8) {
            Text("\(context.score.value)")
                .font(.system(size: 96, weight: .bold, design: .serif))
                .foregroundStyle(GuinnessTheme.scoreColor(context.score.value))
            Text(context.score.label)
                .font(.title3.bold())
                .foregroundStyle(GuinnessTheme.creamFoam)
            Text("Confidence \(Int(context.score.confidence * 100))%")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16))
    }

    private var captionField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Opmerking (optioneel)").font(.caption).foregroundStyle(.secondary)
            TextField("bv. bij de Irish pub…", text: $caption, axis: .vertical)
                .lineLimit(1...3)
                .padding(12)
                .background(.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .foregroundStyle(GuinnessTheme.creamFoam)
    }

    private var actions: some View {
        VStack(spacing: 12) {
            if let postError {
                Text(postError).font(.footnote).foregroundStyle(.red)
            }
            Button(action: post) {
                HStack {
                    if isPosting { ProgressView().tint(.black) }
                    Text(posted ? "Geplaatst ✓" : "Post naar Feed")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(posted ? Color.green : GuinnessTheme.guinnessGold)
                .foregroundStyle(.black)
                .clipShape(Capsule())
            }
            .disabled(isPosting || posted)

            ShareLink(item: Image(uiImage: context.photo), preview: SharePreview("Split the G — \(context.score.value)/10", image: Image(uiImage: context.photo))) {
                Label("Delen via systeem", systemImage: "square.and.arrow.up")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .foregroundStyle(GuinnessTheme.creamFoam)
                    .overlay(Capsule().stroke(.white.opacity(0.25), lineWidth: 1))
            }

            Button("Opnieuw proberen", action: onDismiss)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func post() {
        guard !isPosting, !posted else { return }
        isPosting = true
        postError = nil
        Task {
            defer { isPosting = false }
            do {
                let postId = try await postService.createPost(
                    image: context.photo,
                    score: context.score.value,
                    splitRatio: context.score.splitRatio,
                    caption: caption.isEmpty ? nil : caption
                )
                if let attempt = context.attempt {
                    attempt.postId = postId
                    try? modelContext.save()
                }
                posted = true
            } catch {
                postError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }
}
