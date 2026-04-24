import Foundation

// MARK: - 1. Boards
struct BoardResponse: Codable { let boards: [BoardConfig]? }

struct BoardConfig: Codable, Identifiable {
    var id: String { title_en ?? UUID().uuidString }
    let title_zh: String?, title_en: String?
    let playerCount: Int?
    
    // 🔥 THE FIX: Replaced fragile String arrays with structured NightStep array
    let nightSequence: [NightStep]?
    
    let rules_zh: [String]?, rules_en: [String]?
    let tips_zh: [String]?, tips_en: [String]?
    let roles: [RoleConfig]?
}

struct RoleConfig: Codable {
    let name_zh: String?, name_en: String?
    let count: Int?
    let icon: String?
}

// MARK: - 2. Roles
struct RolesResponse: Codable { let sectionId: String?; let factions: [RoleFaction]? }
struct RoleFaction: Codable, Identifiable {
    var id: String { name_en ?? UUID().uuidString }
    let name_zh: String?, name_en: String?
    let roles: [RoleDetail]?
}
struct RoleDetail: Codable, Identifiable {
    var id: String { name_en ?? UUID().uuidString }
    let name_zh: String?, name_en: String?
    let icon: String?
    let desc_zh: String?, desc_en: String?
    let qa_zh: [RoleQA]?, qa_en: [RoleQA]?
}
struct RoleQA: Codable, Hashable { let q: String?; let a: String? }

// MARK: - 3. Lexicon
struct LexiconResponse: Codable { let sectionId: String?; let terms: [LexiconItem]? }
struct LexiconItem: Codable, Identifiable {
    var id: String { term_en ?? UUID().uuidString }
    let category: String?
    let term_zh: String?, term_en: String?
    let definition_zh: String?, definition_en: String?
}

// MARK: - 4. Flow
struct FlowResponse: Codable { let sectionId: String?; let phases: [FlowPhase]? }
struct FlowPhase: Codable, Identifiable {
    var id: String { phaseGroup ?? UUID().uuidString }
    let phaseGroup: String?
    let title_zh: String?, title_en: String?
    let steps: [FlowStep]?
}
struct FlowStep: Codable, Identifiable {
    var id: String { desc_en ?? UUID().uuidString }
    let desc_zh: String?, desc_en: String?
}

// MARK: - 5. Tactics
struct TacticsResponse: Codable { let sectionId: String?; let tactics: [TacticItem]? }
struct TacticItem: Codable, Identifiable {
    var id: String { name_en ?? UUID().uuidString }
    let name_zh: String?, name_en: String?
    let description_zh: String?, description_en: String?
}

// MARK: - 6. Templates
struct TemplatesResponse: Codable { let sectionId: String?; let templates: [TemplateItem]? }
struct TemplateItem: Codable, Identifiable {
    var id: String { roleId ?? UUID().uuidString }
    let roleId: String?
    let title_zh: String?, title_en: String?
    let scenario_zh: String?, scenario_en: String?
    let script_zh: String?, script_en: String?
}

// MARK: - Universal Data Loader
class GrimoireManager {
    static func load<T: Decodable>(filename: String, as type: T.Type) -> T? {
        guard let url = Bundle.main.url(forResource: filename, withExtension: "json") else {
            print("❌ Missing \(filename).json in Bundle Resources.")
            return nil
        }
        do {
            let data = try Data(contentsOf: url)
            let decoded = try JSONDecoder().decode(T.self, from: data)
            print("✅ Successfully loaded \(filename).json")
            return decoded
        } catch {
            print("❌ Failed to decode \(filename).json: \(error)")
            return nil
        }
    }
}
