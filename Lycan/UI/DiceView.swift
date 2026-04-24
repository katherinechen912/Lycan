import SwiftUI

struct DiceView: View {
    let maxSides: Int
    var onResult: ((Int) -> Void)? // NEW: Callback to pass the result back
    
    @State private var displayValue: Int = 1
    @State private var isRolling = false
    @State private var glowOpacity: Double = 0.0
    @State private var scale: CGFloat = 1.0
    @Environment(\.dismiss) var dismiss // For closing the sheet automatically
    
    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.05, blue: 0.08).ignoresSafeArea()
            
            VStack(spacing: 60) {
                Text("DIGITAL RANDOMIZER")
                    .font(.headline).foregroundColor(.gray).tracking(4).padding(.top, 40)
                
                ZStack {
                    Circle().fill(Color.red).frame(width: 150, height: 150)
                        .blur(radius: isRolling ? 40 : 20).opacity(glowOpacity)
                    
                    RoundedRectangle(cornerRadius: 30)
                        .fill(LinearGradient(colors: [Color(white: 0.15), Color.black], startPoint: .top, endPoint: .bottom))
                        .frame(width: 180, height: 180)
                        .overlay(RoundedRectangle(cornerRadius: 30).stroke(Color.red.opacity(0.5), lineWidth: 2))
                        .shadow(color: .red.opacity(0.3), radius: 20)
                    
                    Text("\(displayValue)")
                        .font(.system(size: 80, weight: .black, design: .monospaced))
                        .foregroundColor(.white).scaleEffect(scale)
                }
                
                Button(action: { rollDigitalDice() }) {
                    Text(isRolling ? "CALCULATING..." : "GENERATE (1-\(maxSides))")
                        .font(.headline).fontWeight(.bold).foregroundColor(.white)
                        .padding(.vertical, 18).frame(width: 250)
                        .background(isRolling ? Color.gray : Color.red).cornerRadius(15)
                }
                .disabled(isRolling)
                
                Spacer()
            }
        }
        .onAppear {
            displayValue = Int.random(in: 1...max(1, maxSides))
            glowOpacity = 0.5
        }
    }
    
    private func rollDigitalDice() {
        guard !isRolling else { return }
        isRolling = true
        let safeSides = max(1, maxSides)
        let finalResult = Int.random(in: 1...safeSides)
        
        let impactMed = UIImpactFeedbackGenerator(style: .medium)
        let impactHeavy = UIImpactFeedbackGenerator(style: .heavy)
        
        withAnimation(.easeInOut(duration: 0.2)) { glowOpacity = 1.0; scale = 0.9 }
        
        var iterations = 0
        Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { timer in
            iterations += 1
            displayValue = Int.random(in: 1...safeSides)
            impactMed.impactOccurred()
            
            if iterations >= 20 {
                timer.invalidate()
                withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) {
                    displayValue = finalResult; scale = 1.2
                }
                impactHeavy.impactOccurred()
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    onResult?(finalResult) // Pass result back to Engine
                    dismiss() // Auto-close the dice screen
                }
            }
        }
    }
}
