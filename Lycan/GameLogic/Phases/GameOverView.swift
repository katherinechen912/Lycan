import SwiftUI

struct GameOverView: View {
    var engine: GameEngine
    var onReturn: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            Text(engine.winner ?? "GAME OVER")
                .font(.largeTitle).fontWeight(.black).foregroundColor(.yellow)
            
            Button("Return to Lobby", action: onReturn)
                .font(.headline).padding().frame(maxWidth: .infinity)
                .background(Color.red).cornerRadius(12).foregroundColor(.white)
        }
        .padding(.horizontal, 40)
    }
}
