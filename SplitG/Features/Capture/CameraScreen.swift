import SwiftUI
import AVFoundation
import SwiftData

struct CameraScreen: View {
    @StateObject private var controller = CameraController()
    @State private var analyzing = false
    @State private var result: ResultContext?
    @State private var cameraAuthorized = false

    @Environment(\.modelContext) private var modelContext

    var body: some View {
        ZStack {
            GuinnessTheme.stoutBlack.ignoresSafeArea()

            if cameraAuthorized {
                CameraView(session: controller.session)
                    .ignoresSafeArea()
                overlay
            } else {
                permissionPrompt
            }
        }
        .task { await requestAccess() }
        .onAppear { controller.start() }
        .onDisappear { controller.stop() }
        .onChange(of: controller.lastPhoto) { _, newPhoto in
            guard let photo = newPhoto else { return }
            analyse(photo)
        }
        .fullScreenCover(item: $result) { ctx in
            ResultView(context: ctx) {
                controller.lastPhoto = nil
                result = nil
            }
        }
    }

    private var overlay: some View {
        VStack {
            Spacer()
            GuideFrame()
                .frame(width: 280, height: 200)
                .padding(.bottom, 24)
            Text("Centreer de GUINNESS-G in het kader")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.85))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.black.opacity(0.5), in: Capsule())
            Spacer()

            Button {
                controller.capture()
            } label: {
                Circle()
                    .fill(.white)
                    .frame(width: 76, height: 76)
                    .overlay(Circle().stroke(GuinnessTheme.guinnessGold, lineWidth: 4).padding(6))
                    .overlay {
                        if analyzing || controller.isCapturing {
                            ProgressView().tint(.black)
                        }
                    }
            }
            .disabled(analyzing || controller.isCapturing)
            .padding(.bottom, 32)
        }
    }

    private var permissionPrompt: some View {
        VStack(spacing: 16) {
            Image(systemName: "camera.fill")
                .font(.system(size: 40))
                .foregroundStyle(GuinnessTheme.guinnessGold)
            Text("Camera-toegang nodig")
                .font(.headline)
                .foregroundStyle(GuinnessTheme.creamFoam)
            Text("Ga naar Instellingen → Split the G en sta de camera toe om je pint te scoren.")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 32)
            Button("Open instellingen") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(GuinnessTheme.guinnessGold)
        }
    }

    private func requestAccess() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            cameraAuthorized = true
        case .notDetermined:
            cameraAuthorized = await AVCaptureDevice.requestAccess(for: .video)
        default:
            cameraAuthorized = false
        }
        if cameraAuthorized { controller.configure() }
    }

    private func analyse(_ photo: UIImage) {
        analyzing = true
        SplitDetector.analyse(image: photo) { outcome in
            analyzing = false
            switch outcome {
            case .success(let score):
                persist(photo: photo, score: score)
            case .failure:
                let fallback = SplitScore(value: 1, label: "Geen logo herkend", splitRatio: 0.5, confidence: 0)
                result = ResultContext(photo: photo, score: fallback, persisted: false)
            }
        }
    }

    private func persist(photo: UIImage, score: SplitScore) {
        let id = UUID()
        do {
            let fileName = try ImageStore.save(photo, id: id)
            let attempt = Attempt(
                id: id,
                score: score.value,
                label: score.label,
                splitRatio: score.splitRatio,
                confidence: score.confidence,
                imageFileName: fileName
            )
            modelContext.insert(attempt)
            try? modelContext.save()
            result = ResultContext(photo: photo, score: score, attempt: attempt, persisted: true)
        } catch {
            result = ResultContext(photo: photo, score: score, persisted: false)
        }
    }
}

private struct GuideFrame: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .stroke(GuinnessTheme.guinnessGold, style: StrokeStyle(lineWidth: 2, dash: [8, 6]))
            .overlay(alignment: .center) {
                Rectangle()
                    .fill(GuinnessTheme.guinnessGold.opacity(0.5))
                    .frame(height: 1)
            }
    }
}

struct ResultContext: Identifiable {
    let id = UUID()
    let photo: UIImage
    let score: SplitScore
    var attempt: Attempt?
    let persisted: Bool
}
