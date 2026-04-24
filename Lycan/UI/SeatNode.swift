import SwiftUI

// MARK: - Seat Node
// Displays one seat in the grid and supports:
// - alive / dead state
// - sheriff badge
// - revealed idiot badge
// - judge mode role visibility
// - selection glow

struct SeatNode: View {
    let number: Int
    let engine: GameEngine
    let isGodMode: Bool
    let accentColor: Color
    let secondaryAccent: Color
    let allowSelection: Bool

    private var player: Player? {
        let index = number - 1
        guard index >= 0 && index < engine.players.count else { return nil }
        return engine.players[index]
    }

    private var isDead: Bool {
        !(player?.isAlive ?? true)
    }

    private var isSheriff: Bool {
        player?.isSheriff ?? false
    }

    private var isSelected: Bool {
        engine.selectedTargetSeat == number
    }

    private var isGuardRestricted: Bool {
        if engine.currentPhase == .nightPhase && engine.activeRoleAtNight == .guardRole {
            return engine.lastGuardedSeat == number
        }
        return false
    }

    var body: some View {
        Button(action: {
            guard allowSelection else { return }

            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()

            engine.selectTarget(seatNumber: number)
        }) {
            VStack(spacing: 8) {
                ZStack(alignment: .topTrailing) {
                    Circle()
                        .fill(Color.white.opacity(0.06))
                        .frame(width: 66, height: 66)
                        .overlay(
                            Circle()
                                .stroke(borderColor, lineWidth: isSelected ? 2.2 : 1.2)
                        )
                        .shadow(color: isSelected ? accentColor.opacity(0.28) : .clear, radius: 12)

                    seatMainContent

                    if isSheriff {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.yellow)
                            .offset(x: 2, y: -2)
                    }
                }

                VStack(spacing: 4) {
                    Text(bottomPrimaryText)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(bottomPrimaryColor)
                        .multilineTextAlignment(.center)
                        .frame(width: 88)

                    if engine.currentRevealedIdiotSeats().contains(number) {
                        Text("IDIOT REVEALED")
                            .font(.system(size: 8, weight: .black, design: .monospaced))
                            .foregroundColor(.yellow)
                            .tracking(1)
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(!allowSelection || isDead || isGuardRestricted)
        .opacity((isDead || isGuardRestricted || !allowSelection) ? 0.48 : 1.0)
    }

    // MARK: - Main Circle Content

    @ViewBuilder
    private var seatMainContent: some View {
        if isDead {
            Image(systemName: "xmark")
                .font(.system(size: 20, weight: .black))
                .foregroundColor(.red)
        } else if isGuardRestricted {
            Image(systemName: "lock.slash.fill")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.orange)
        } else {
            Text("\(number)")
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundColor(.white)
        }
    }

    // MARK: - Bottom Labels

    private var bottomPrimaryText: String {
        if isGodMode {
            return player?.role?.rawValue ?? "Unknown"
        } else {
            return isDead ? "DEAD" : (player?.name ?? "Seat \(number)").uppercased()
        }
    }

    private var bottomPrimaryColor: Color {
        if isDead {
            return .red
        }

        if isGodMode {
            return secondaryAccent
        }

        return .white.opacity(0.62)
    }

    // MARK: - Border

    private var borderColor: Color {
        if isGuardRestricted {
            return .orange
        }
        if isSelected {
            return accentColor
        }
        if isDead {
            return .red.opacity(0.55)
        }
        return Color.white.opacity(0.18)
    }
}
