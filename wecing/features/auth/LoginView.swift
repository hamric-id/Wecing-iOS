import SwiftUI
import wecingdomain

struct LoginView: View {
    @State private var viewModel: AuthViewModel

    init(viewModel: AuthViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.04, green: 0.04, blue: 0.05),
                    Color.black
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 28) {
                Spacer()

                VStack(spacing: 14) {
                    Image("wecing_logo")
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 240)
                        .accessibilityLabel("WECING")

                    Text(subtitleText)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                }

                contentCard
                    .frame(maxWidth: 420)

                Spacer()

                Text("Copyright ©2026 Hamric")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.42))
                    .padding(.bottom, 12)
            }
            .padding(.horizontal, 24)
        }
        .preferredColorScheme(.dark)
        .task {
            await viewModel.restoreSession()
        }
    }

    private var subtitleText: String {
        switch viewModel.state {
        case .authenticated:
            return "Home Screen"
        case .failed:
            return "Sign-in interrupted"
        default:
            return "Sign in to Enter"
        }
    }

    @ViewBuilder
    private var contentCard: some View {
        switch viewModel.state {
        case .idle:
            VStack(spacing: 14) {
                Button {
                    Task { await viewModel.signInWithGoogle() }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "globe")
                            .font(.body.weight(.medium))
                        Text("Login with Google")
                            .font(.body.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(.white)
                    .foregroundStyle(.black)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }

        case .loading:
            VStack(spacing: 14) {
                ProgressView()
                    .tint(.white)
                Text("Verifying account…")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.7))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28)
            .background(surfaceFill)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(surfaceBorder)

        case .authenticated(let user):
            VStack(spacing: 18) {
                HStack(spacing: 14) {
                    AvatarImageView(url: user.avatarURL, size: 54)
                        .clipShape(Circle())
                        .overlay(
                            Circle()
                                .stroke(.white.opacity(0.22), lineWidth: 1)
                        )

                    VStack(alignment: .leading, spacing: 3) {
                        Text(user.displayName ?? "Wecinger")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        Text(user.email)
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.68))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)
                }

                Divider()
                    .overlay(.white.opacity(0.12))

                Button(role: .destructive) {
                    Task { await viewModel.signOut() }
                } label: {
                    Text("Sign Out")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .foregroundStyle(.white)
                        .background(.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(.white.opacity(0.16), lineWidth: 1)
                        )
                }
            }
            .padding(18)
            .background(surfaceFill)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(surfaceBorder)

        case .failed(let message):
            VStack(spacing: 14) {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)

                Button {
                    Task { await viewModel.signInWithGoogle() }
                } label: {
                    Text("Try Again")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(.white)
                        .foregroundStyle(.black)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            .padding(18)
            .background(Color.white.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(.white.opacity(0.24), lineWidth: 1)
            )
        }
    }

    private var surfaceFill: Color {
        Color.white.opacity(0.05)
    }

    private var surfaceBorder: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .stroke(.white.opacity(0.14), lineWidth: 1)
    }
}
