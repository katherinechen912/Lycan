import SwiftUI

struct GrimoireView: View {
    @Bindable var appState: AppState
    
    @State private var selectedTab: String = "Boards"
    let tabs = ["Boards", "Roles", "Lexicon", "Flow", "Tactics", "Templates"]
    
    // Database Storage
    @State private var boards: [BoardConfig] = []
    @State private var factions: [RoleFaction] = []
    @State private var terms: [LexiconItem] = []
    @State private var phases: [FlowPhase] = []
    @State private var tactics: [TacticItem] = []
    @State private var templates: [TemplateItem] = []
    
    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.05, blue: 0.08).ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Main Header
                Text(appState.localized("GRIMOIRE", "法典"))
                    .font(.system(size: 28, weight: .black, design: .monospaced))
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                
                // Navigation Grid
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 10) {
                    ForEach(tabs, id: \.self) { tab in
                        Button(action: { selectedTab = tab }) {
                            Text(tab)
                                .font(.footnote)
                                .fontWeight(.bold)
                                .padding(.vertical, 8)
                                .frame(maxWidth: .infinity)
                                .background(selectedTab == tab ? Color.red : Color(white: 0.15))
                                .foregroundColor(selectedTab == tab ? .white : .gray)
                                .cornerRadius(12)
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 15)
                
                // Content Rendering
                                ScrollView {
                                    VStack(spacing: 15) {
                                        if selectedTab == "Boards" {
                                            if boards.isEmpty { ErrorStateView(fileName: "Boards.json") }
                                            ForEach(boards) { board in
                                                // NEW: Wrapped the card in a NavigationLink
                                                NavigationLink(destination: BoardDetailView(board: board, appState: appState)) {
                                                    BoardDetailCard(board: board, appState: appState)
                                                }
                                                .buttonStyle(.plain) // Prevents the link from turning everything blue
                                            }
                                            
                                        } else if selectedTab == "Roles" {
                                            if factions.isEmpty { ErrorStateView(fileName: "Roles.json") }
                                            ForEach(factions) { faction in
                                                let title = appState.language == .chinese ? (faction.name_zh ?? "") : (faction.name_en ?? "")
                                                Text(title)
                                                    .font(.title3).bold().foregroundColor(.red).frame(maxWidth: .infinity, alignment: .leading)
                                                
                                                ForEach(faction.roles ?? []) { role in
                                                    // NEW: Wrapped the card in a NavigationLink
                                                    NavigationLink(destination: RoleDetailView(role: role, appState: appState)) {
                                                        RoleDetailCard(role: role, appState: appState)
                                                    }
                                                    .buttonStyle(.plain)
                                                }
                                            }
                            
                        } else if selectedTab == "Lexicon" {
                            if terms.isEmpty { ErrorStateView(fileName: "Lexicon.json") }
                            ForEach(terms) { term in
                                let title = appState.language == .chinese ? (term.term_zh ?? "") : (term.term_en ?? "")
                                let sub = appState.language == .chinese ? (term.definition_zh ?? "") : (term.definition_en ?? "")
                                TextCard(title: title, subtitle: sub)
                            }
                            
                        } else if selectedTab == "Flow" {
                            if phases.isEmpty { ErrorStateView(fileName: "Flow.json") }
                            ForEach(phases) { phase in
                                let title = appState.language == .chinese ? (phase.title_zh ?? "") : (phase.title_en ?? "")
                                Text(title)
                                    .font(.title3).bold().foregroundColor(.red).frame(maxWidth: .infinity, alignment: .leading)
                                
                                ForEach(phase.steps ?? []) { step in
                                    let sub = appState.language == .chinese ? (step.desc_zh ?? "") : (step.desc_en ?? "")
                                    TextCard(title: "", subtitle: sub)
                                }
                            }
                            
                        } else if selectedTab == "Tactics" {
                            if tactics.isEmpty { ErrorStateView(fileName: "Tactics.json") }
                            ForEach(tactics) { tactic in
                                let title = appState.language == .chinese ? (tactic.name_zh ?? "") : (tactic.name_en ?? "")
                                let sub = appState.language == .chinese ? (tactic.description_zh ?? "") : (tactic.description_en ?? "")
                                TextCard(title: title, subtitle: sub)
                            }
                            
                        } else if selectedTab == "Templates" {
                            if templates.isEmpty { ErrorStateView(fileName: "Templates.json") }
                            ForEach(templates) { template in
                                let title = appState.language == .chinese ? (template.title_zh ?? "") : (template.title_en ?? "")
                                let sub = appState.language == .chinese ? (template.script_zh ?? "") : (template.script_en ?? "")
                                TextCard(title: title, subtitle: sub)
                            }
                        }
                    }
                    .padding()
                }
            }
        }
        .onAppear {
            // Safely unwrap the arrays using ?? [] so they are never nil
            if let b = GrimoireManager.load(filename: "Boards", as: BoardResponse.self) { self.boards = b.boards ?? [] }
            if let r = GrimoireManager.load(filename: "Roles", as: RolesResponse.self) { self.factions = r.factions ?? [] }
            if let l = GrimoireManager.load(filename: "Lexicon", as: LexiconResponse.self) { self.terms = l.terms ?? [] }
            if let f = GrimoireManager.load(filename: "Flow", as: FlowResponse.self) { self.phases = f.phases ?? [] }
            if let t = GrimoireManager.load(filename: "Tactics", as: TacticsResponse.self) { self.tactics = t.tactics ?? [] }
            if let tmp = GrimoireManager.load(filename: "Templates", as: TemplatesResponse.self) { self.templates = tmp.templates ?? [] }
        }
    }
}

// MARK: - Component: Board Detail Card
struct BoardDetailCard: View {
    var board: BoardConfig
    var appState: AppState
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Safely unwrap titles
            let title = appState.language == .chinese ? (board.title_zh ?? "Unknown") : (board.title_en ?? "Unknown")
            Text(title).font(.headline).foregroundColor(.white)
            
            let rules = appState.language == .chinese ? board.rules_zh : board.rules_en
            if let firstRule = rules?.first {
                Text(firstRule).font(.subheadline).foregroundColor(.gray).lineSpacing(4)
            }
            
            Divider().background(Color.gray.opacity(0.3))
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 15) {
                    // Safely unwrap the roles array, using index as the safe ID
                    let safeRoles = board.roles ?? []
                    ForEach(Array(safeRoles.enumerated()), id: \.offset) { index, role in
                        VStack(spacing: 6) {
                            Image(role.icon ?? "person.crop.square")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 45, height: 45)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.red.opacity(0.5), lineWidth: 1))
                            
                            let roleName = appState.language == .chinese ? (role.name_zh ?? "") : (role.name_en ?? "")
                            Text("\(roleName) x\(role.count ?? 1)")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.gray)
                        }
                    }
                }
            }
        }
        .padding().background(Color(white: 0.12)).cornerRadius(15)
    }
}

// MARK: - Component: Role Detail Card
struct RoleDetailCard: View {
    var role: RoleDetail
    var appState: AppState
    
    var body: some View {
        HStack(alignment: .top, spacing: 15) {
            Image(role.icon ?? "person.crop.square")
                .resizable()
                .scaledToFit()
                .frame(width: 60, height: 60)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            
            VStack(alignment: .leading, spacing: 6) {
                let name = appState.language == .chinese ? (role.name_zh ?? "") : (role.name_en ?? "")
                Text(name).font(.headline).foregroundColor(.white)
                
                let desc = appState.language == .chinese ? (role.desc_zh ?? "") : (role.desc_en ?? "")
                Text(desc).font(.subheadline).foregroundColor(.gray).lineSpacing(4)
            }
        }
        .padding().frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(white: 0.12)).cornerRadius(12)
    }
}

// MARK: - Component: Universal Text Card
struct TextCard: View {
    var title: String
    var subtitle: String?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !title.isEmpty {
                Text(title).font(.headline).foregroundColor(.white)
            }
            if let sub = subtitle, !sub.isEmpty {
                Text(sub).font(.subheadline).foregroundColor(.gray).lineSpacing(4)
            }
        }
        .padding().frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(white: 0.12)).cornerRadius(12)
    }
}

// MARK: - Component: Missing Data Error
struct ErrorStateView: View {
    var fileName: String
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundColor(.red).font(.largeTitle)
            Text("Failed to load \(fileName)").foregroundColor(.white).bold()
            Text("Ensure the file exists in 'Copy Bundle Resources' and has no JSON syntax errors.").foregroundColor(.gray).multilineTextAlignment(.center).font(.caption)
        }
        .padding().frame(maxWidth: .infinity).background(Color(white: 0.12)).cornerRadius(12)
    }
}
