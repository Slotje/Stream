import SwiftUI
import AuthenticationServices

struct SignInView: View {
    @EnvironmentObject private var auth: AuthService

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Text("Split the G")
                .font(.system(size: 48, weight: .bold, design: .serif))
                .foregroundStyle(GuinnessTheme.guinnessGold)

            Text("Log in om je scores met vrienden te delen.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(GuinnessTheme.creamFoam)
                .padding(.horizontal, 40)

            Spacer()

            SignInWithAppleButton(.signIn, onRequest: { request in
                auth.prepareAppleRequest(request)
            }, onCompletion: { result in
                Task { await auth.handleAppleCompletion(result) }
            })
            .signInWithAppleButtonStyle(.white)
            .frame(height: 50)
            .padding(.horizontal, 32)

            if let error = auth.lastError {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .padding(.horizontal, 32)
            }

            Spacer().frame(height: 40)
        }
    }
}
