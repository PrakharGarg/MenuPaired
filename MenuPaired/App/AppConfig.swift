import Foundation

enum AppConfig {
    static var claudeAPIKey: String {
        guard let key = Bundle.main.infoDictionary?["CLAUDE_API_KEY"] as? String,
              !key.isEmpty,
              key != "YOUR_CLAUDE_API_KEY_HERE" else {
            fatalError("CLAUDE_API_KEY is not set. Add it to Config.xcconfig.")
        }
        return key
    }
}
