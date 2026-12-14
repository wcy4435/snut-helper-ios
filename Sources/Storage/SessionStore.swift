import Foundation
import Security

final class SessionStore {
    static let shared = SessionStore()

    private let defaults = UserDefaults.standard
    private let service = "com.snut.assistant.ios"

    private init() {}

    // MARK: - Keychain Secure Strings (Credentials & Cookies)

    func saveSecret(_ value: String, for key: String) {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
        SecItemDelete(query as CFDictionary)
        guard !value.isEmpty else { return }
        var attrs = query
        attrs[kSecValueData as String] = data
        attrs[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(attrs as CFDictionary, nil)
        if status != errSecSuccess {
            // Resilient fallback for simulators / emulators without Keychain entitlement
            defaults.set(value, forKey: "fallback_\(key)")
        }
    }

    func loadSecret(for key: String) -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        if SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
           let data = result as? Data,
           let str = String(data: data, encoding: .utf8) {
            return str
        }
        return defaults.string(forKey: "fallback_\(key)") ?? ""
    }

    // MARK: - Preferences

    var studentId: String {
        get { loadSecret(for: "student_id") }
        set { saveSecret(newValue, for: "student_id") }
    }

    var casPassword: String {
        get { loadSecret(for: "cas_password") }
        set { saveSecret(newValue, for: "cas_password") }
    }

    var casCookies: String {
        get { loadSecret(for: "cas_cookies") }
        set { saveSecret(newValue, for: "cas_cookies") }
    }

    var snutCookies: String {
        get { loadSecret(for: "snut_cookies") }
        set { saveSecret(newValue, for: "snut_cookies") }
    }

    var chaoxingPhone: String {
        get { loadSecret(for: "chaoxing_phone") }
        set { saveSecret(newValue, for: "chaoxing_phone") }
    }

    var chaoxingPassword: String {
        get { loadSecret(for: "chaoxing_password") }
        set { saveSecret(newValue, for: "chaoxing_password") }
    }

    var loginMode: LoginMode {
        get { LoginMode(rawValue: defaults.string(forKey: "login_mode") ?? "") ?? .cas }
        set { defaults.set(newValue.rawValue, forKey: "login_mode") }
    }

    var currentWeek: Int {
        get {
            let w = defaults.integer(forKey: "current_week")
            return (1...25).contains(w) ? w : 15
        }
        set { defaults.set(min(max(newValue, 1), 25), forKey: "current_week") }
    }

    var skin: AppSkin {
        get { AppSkin(rawValue: defaults.string(forKey: "app_skin") ?? "") ?? .ocean }
        set { defaults.set(newValue.rawValue, forKey: "app_skin") }
    }

    var darkModePreference: Int { // 0 = System, 1 = Light, 2 = Dark
        get { defaults.integer(forKey: "dark_mode_pref") }
        set { defaults.set(newValue, forKey: "dark_mode_pref") }
    }

    // MARK: - JSON Collections

    func saveCodable<T: Encodable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        }
    }

    func loadCodable<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
