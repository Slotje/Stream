import SwiftUI

struct OnboardingView: View {
    let onFinish: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image("PerfectSplitReference")
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 320)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(GuinnessTheme.guinnessGold, lineWidth: 2)
                )
                .padding(.horizontal, 32)

            VStack(spacing: 12) {
                Text("Split the G")
                    .font(.system(size: 42, weight: .bold, design: .serif))
                    .foregroundStyle(GuinnessTheme.guinnessGold)

                Text("Neem een slok Guinness tot het bierniveau precies door het midden van de G op je glas loopt. Maak dan een foto — wij geven je een score van 1 tot 10.")
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(GuinnessTheme.creamFoam)
                    .padding(.horizontal, 24)
            }

            Spacer()

            Button(action: onFinish) {
                Text("Start")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(GuinnessTheme.guinnessGold)
                    .foregroundStyle(.black)
                    .clipShape(Capsule())
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 32)
        }
    }
}
