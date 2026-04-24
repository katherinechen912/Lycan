import SwiftUI

// MARK: - Role Detail View
struct RoleDetailView: View {
    let role: RoleDetail
    
    // 保持使用 @Bindable 确保状态同步
    @Bindable var appState: AppState
    
    var body: some View {
        ScrollView {
            VStack(spacing: 25) {
                // 1. Large Hero Image
                if let iconName = role.icon {
                    Image(iconName)
                        .resizable().scaledToFit().frame(maxWidth: .infinity, maxHeight: 300)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .shadow(color: .red.opacity(0.4), radius: 20, x: 0, y: 10)
                        .padding(.horizontal, 30).padding(.top, 20)
                }
                
                // 2. Role Title
                // FIX: Changed currentLanguage to language
                let roleName = appState.language == .chinese ? (role.name_zh ?? "未知") : (role.name_en ?? "Unknown")
                Text(roleName.uppercased())
                    .font(.system(size: 38, weight: .black, design: .serif))
                    .foregroundColor(.white).tracking(2)
                
                // 3. Description Section
                VStack(alignment: .leading, spacing: 10) {
                    Text(appState.localized("DESCRIPTION", "角色介绍"))
                        .font(.headline).foregroundColor(.red)
                    
                    // FIX: Changed currentLanguage to language
                    let desc = appState.language == .chinese ? (role.desc_zh ?? "") : (role.desc_en ?? "")
                    Text(desc)
                        .font(.body).foregroundColor(Color(white: 0.8)).lineSpacing(6)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 25)
                
                // 4. Q&A Section
                // FIX: Changed currentLanguage to language
                let qaList = appState.language == .chinese ? role.qa_zh : role.qa_en
                if let qaList = qaList, !qaList.isEmpty {
                    VStack(alignment: .leading, spacing: 15) {
                        Text(appState.localized("FAQ", "常见问题"))
                            .font(.headline).foregroundColor(.red).padding(.top, 10)
                        
                        ForEach(qaList, id: \.self) { qa in
                            VStack(alignment: .leading, spacing: 5) {
                                Text("Q: \(qa.q ?? "")").fontWeight(.bold).foregroundColor(.white)
                                Text("A: \(qa.a ?? "")").foregroundColor(.gray)
                            }
                            .padding().background(Color(white: 0.12)).cornerRadius(12)
                        }
                    }
                    .padding(.horizontal, 25)
                }
                Spacer(minLength: 40)
            }
        }
        .background(Color(red: 0.05, green: 0.05, blue: 0.08).ignoresSafeArea())
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }
}
