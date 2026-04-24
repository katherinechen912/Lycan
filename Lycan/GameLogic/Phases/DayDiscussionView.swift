import SwiftUI

struct DayDiscussionView: View {
    // This tells the view to look for the GameEngine class
    @Bindable var engine: GameEngine
    @Binding var timeRemaining: Int
    @Binding var isTimerRunning: Bool
    @Binding var showDice: Bool
    
    var body: some View {
        VStack(spacing: 15) {
            Text("Day \(engine.dayCount) Discussion")
                .font(.headline)
                .foregroundColor(.white)
            
            // Discussion UI logic...
            HStack(spacing: 20) {
                Text("\(timeRemaining / 60):\(String(format: "%02d", timeRemaining % 60))")
                    .font(.title).bold().foregroundColor(.white)
                
                Button(action: { isTimerRunning.toggle() }) {
                    Image(systemName: isTimerRunning ? "pause.fill" : "play.fill")
                        .foregroundColor(.white)
                }
                
                Button(action: { showDice = true }) {
                    Image(systemName: "dice.fill")
                        .foregroundColor(.red)
                }
            }
        }
    }
}
