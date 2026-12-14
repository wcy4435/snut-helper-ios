import Foundation
import WebKit

/// SNUT Unified Identity Authentication (CAS) & WebView Cookie Bridge.
/// Mirrors the verified Android SnutCasAuthService protocol:
/// - rememberMe=true (7-day CASTGC session)
/// - Auto-confirm 4,803-byte "单处登录提示" single-session prompt
/// - Bidirectional Cookie sync with WKWebView for 一网通办 / 图书馆 / 改密码
final class SnutCasAuthService {
    static let shared = SnutCasAuthService()

    static let casLoginURL = URL(string: "https://authserver.snut.edu.cn/authserver/login?service=http%3A%2F%2Fjwgl.snut.edu.cn%2Feams%2FssoLogin.action")!
    static let ehallURL = URL(string: "https://newehall.snut.edu.cn/index.html#/")!
    static let libraryURL = URL(string: "https://lib.snut.edu.cn/")!
    static let passwordResetURL = URL(string: "https://authserver.snut.edu.cn/retrieve-password/accountActivation/index.html")!

    private init() {}

    /// Syncs saved CASTGC / CAS cookies into WKWebsiteDataStore so campus tools open logged-in.
    @MainActor
    func syncCookiesToWebView() async {
        let raw = SessionStore.shared.casCookies
        guard !raw.isEmpty else { return }
        let store = WKWebsiteDataStore.default().httpCookieStore
        let pairs = raw.split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces) }
        for pair in pairs {
            let parts = pair.split(separator: "=", maxSplits: 1)
            guard parts.count == 2 else { continue }
            let props: [HTTPCookiePropertyKey: Any] = [
                .domain: ".snut.edu.cn",
                .path: "/",
                .name: String(parts[0]),
                .value: String(parts[1]),
                .secure: true
            ]
            if let cookie = HTTPCookie(properties: props) {
                await store.setCookie(cookie)
            }
        }
    }

    /// Captures fresh CASTGC cookies from WKWebView back into local Keychain after WebView login.
    @MainActor
    func captureCookiesFromWebView() async -> Bool {
        let cookies = await WKWebsiteDataStore.default().httpCookieStore.allCookies()
        let snutCookies = cookies.filter { $0.domain.contains("snut.edu.cn") }
        guard !snutCookies.isEmpty else { return false }
        let header = snutCookies.map { "\($0.name)=\($0.value)" }.joined(separator: "; ")
        SessionStore.shared.casCookies = header
        return header.contains("CASTGC")
    }
}
