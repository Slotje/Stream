import SwiftUI

struct PostCardView: View {
    let post: Post

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(post.displayName)
                        .font(.headline)
                        .foregroundStyle(GuinnessTheme.creamFoam)
                    Text("@\(post.username)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(post.score)/10")
                    .font(.title3.bold())
                    .foregroundStyle(GuinnessTheme.scoreColor(post.score))
            }

            AsyncImage(url: URL(string: post.imageURL)) { phase in
                switch phase {
                case .empty:
                    Rectangle().fill(.white.opacity(0.05))
                        .aspectRatio(1, contentMode: .fit)
                        .overlay(ProgressView())
                case .success(let img):
                    img.resizable().scaledToFill()
                case .failure:
                    Rectangle().fill(.white.opacity(0.05))
                        .aspectRatio(1, contentMode: .fit)
                        .overlay(Image(systemName: "photo").foregroundStyle(.secondary))
                @unknown default:
                    EmptyView()
                }
            }
            .frame(maxWidth: .infinity)
            .aspectRatio(1, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            if let caption = post.caption, !caption.isEmpty {
                Text(caption)
                    .font(.callout)
                    .foregroundStyle(GuinnessTheme.creamFoam)
            }

            Text(post.createdAt.formatted(.relative(presentation: .numeric)))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 16))
    }
}
