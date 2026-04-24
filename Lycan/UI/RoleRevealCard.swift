import SwiftUI

// MARK: - Role Reveal Card
// This card uses a 3D flip interaction.
// Tap once to reveal the role.
// After a short delay, the role is automatically concealed again.

struct RoleRevealCard: View {
    let roleName: String
    let roleDescription: String
    let accentColor: Color
    let secondaryAccent: Color

    @State private var isFlipped = false
    @State private var hasAutoHidden = false

    var body: some View {
        ZStack {
            cardBack
                .opacity(isFlipped && !hasAutoHidden ? 0 : 1)

            cardFront
                .opacity(isFlipped && !hasAutoHidden ? 1 : 0)
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))

            if hasAutoHidden {
                hiddenOverlay
            }
        }
        .frame(width: 292, height: 432)
        .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.75)
        .onTapGesture {
            guard !hasAutoHidden else { return }

            let generator = UIImpactFeedbackGenerator(style: .heavy)
            generator.impactOccurred()

            withAnimation(.spring(response: 0.68, dampingFraction: 0.76)) {
                isFlipped.toggle()
            }

            if !isFlipped {
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                    withAnimation(.easeInOut(duration: 0.45)) {
                        hasAutoHidden = true
                    }
                }
            }
        }
    }

    // MARK: - Back

    private var cardBack: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 30)
                .fill(Color.white.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 30)
                        .stroke(accentColor.opacity(0.42), lineWidth: 1.4)
                )
                .shadow(color: accentColor.opacity(0.25), radius: 24, y: 12)

            VStack(spacing: 20) {
                ZStack {
                    Circle()
                        .fill(accentColor.opacity(0.20))
                        .frame(width: 118, height: 118)
                        .blur(radius: 10)

                    Image(systemName: "sparkles.rectangle.stack.fill")
                        .font(.system(size: 54, weight: .bold))
                        .foregroundColor(.white.opacity(0.86))
                }

                Text("TAP TO REVEAL")
                    .font(.system(size: 17, weight: .black, design: .monospaced))
                    .foregroundColor(.white.opacity(0.74))
                    .tracking(2)

                Text("PRIVATE ROLE CARD")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.45))
                    .tracking(3)
            }
        }
    }

    // MARK: - Front

    private var cardFront: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 30)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.08),
                            Color.white.opacity(0.04),
                            Color.black.opacity(0.10)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 30)
                        .stroke(secondaryAccent.opacity(0.46), lineWidth: 1.4)
                )
                .shadow(color: secondaryAccent.opacity(0.22), radius: 24, y: 12)

            VStack(spacing: 22) {
                Text("YOUR IDENTITY")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.62))
                    .tracking(3)

                Text(roleName.uppercased())
                    .font(.system(size: 30, weight: .black, design: .serif))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18)

                RoundedRectangle(cornerRadius: 999)
                    .fill(
                        LinearGradient(
                            colors: [
                                accentColor.opacity(0.0),
                                accentColor,
                                accentColor.opacity(0.0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 180, height: 2)

                Text(roleDescription)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white.opacity(0.74))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 22)
            }
        }
    }

    // MARK: - Hidden Overlay

    private var hiddenOverlay: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 30)
                .fill(Color.black.opacity(0.68))
                .overlay(
                    RoundedRectangle(cornerRadius: 30)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )

            VStack(spacing: 14) {
                Image(systemName: "eye.slash.fill")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(accentColor)

                Text("ROLE HIDDEN")
                    .font(.system(size: 16, weight: .black, design: .monospaced))
                    .foregroundColor(.white.opacity(0.82))
                    .tracking(2)

                Text("Your identity has been automatically concealed.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white.opacity(0.52))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }
        }
    }
}
