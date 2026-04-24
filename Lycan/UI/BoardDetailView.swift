import SwiftUI

// MARK: - Board Detail View
struct BoardDetailView: View {
    let board: BoardConfig
    var appState: AppState
    
    var body: some View {
        ScrollView {
            VStack(spacing: 30) {
                // 1. Header
                VStack(spacing: 8) {
                    let title = appState.language == .chinese ? (board.title_zh ?? "未知") : (board.title_en ?? "Unknown")
                    Text(title.uppercased())
                        .font(.system(size: 32, weight: .black, design: .serif))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
                    
                    Text("\(board.playerCount ?? 0) PLAYERS")
                        .font(.headline)
                        .foregroundColor(.red)
                        .tracking(2)
                }
                .padding(.top, 30)
                
                // 2. Role Composition
                if let roles = board.roles, !roles.isEmpty {
                    VStack(alignment: .leading, spacing: 15) {
                        Text(appState.localized("ROLE COMPOSITION", "角色配置"))
                            .font(.caption).fontWeight(.bold).foregroundColor(.gray)
                        
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 15) {
                            ForEach(roles, id: \.name_en) { roleConfig in
                                HStack {
                                    Image(roleConfig.icon ?? "questionmark.circle")
                                        .resizable().scaledToFit().frame(width: 30, height: 30)
                                    let roleName = appState.language == .chinese ? (roleConfig.name_zh ?? "") : (roleConfig.name_en ?? "")
                                    Text("\(roleName) x\(roleConfig.count ?? 0)")
                                        .font(.subheadline).foregroundColor(.white)
                                    Spacer()
                                }
                                .padding().background(Color(white: 0.15)).cornerRadius(10)
                            }
                        }
                    }
                    .padding(.horizontal, 25)
                }
                
                // 3. Rules Section
                let rules = appState.language == .chinese ? board.rules_zh : board.rules_en
                if let rules = rules, !rules.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(appState.localized("RULES", "规则说明"))
                            .font(.caption).fontWeight(.bold).foregroundColor(.gray)
                        
                        ForEach(rules, id: \.self) { rule in
                            HStack(alignment: .top) {
                                Text("•").foregroundColor(.red)
                                Text(rule).foregroundColor(Color(white: 0.8)).font(.body).lineSpacing(4)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 25)
                }
                Spacer(minLength: 40)
            }
        }
        .background(Color(red: 0.05, green: 0.05, blue: 0.08).ignoresSafeArea())
    }
}
