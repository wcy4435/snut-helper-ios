import CommonCrypto
import Foundation

enum ChaoxingSyncResult {
    case success([HomeworkItem])
    case error(String)
}

/// Real Chaoxing (超星学习通) AES-128-CBC Login & Concurrent Homework Sync ported from Android ChaoxingSyncService.kt.
final class ChaoxingSyncService {
    static let shared = ChaoxingSyncService()
    private let aesKey = "u2oh6Vu^HWe4_AES"
    private let desktopUA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"

    private init() {}

    func loginAndSync(phone: String, password: String) async -> ChaoxingSyncResult {
        let p = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        let pw = password.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !p.isEmpty, !pw.isEmpty else {
            return .error("请输入学习通手机号和密码")
        }
        guard let encUser = aesEncryptBase64(p), let encPass = aesEncryptBase64(pw) else {
            return .error("本地加密失败")
        }

        let cfg = URLSessionConfiguration.ephemeral
        cfg.httpCookieAcceptPolicy = .always
        cfg.httpShouldSetCookies = true
        let session = URLSession(configuration: cfg)

        do {
            // 1. Login via fanyalogin
            guard let loginURL = URL(string: "https://passport2.chaoxing.com/fanyalogin") else {
                return .error("登录地址异常")
            }
            var req = URLRequest(url: loginURL)
            req.httpMethod = "POST"
            req.setValue("application/x-www-form-urlencoded; charset=UTF-8", forHTTPHeaderField: "Content-Type")
            req.setValue(desktopUA, forHTTPHeaderField: "User-Agent")
            req.setValue("https://passport2.chaoxing.com", forHTTPHeaderField: "Origin")
            req.setValue("https://passport2.chaoxing.com/login", forHTTPHeaderField: "Referer")
            let bodyStr = "fid=-1&uname=\(urlEncode(encUser))&password=\(urlEncode(encPass))&refer=https%3A%2F%2Fi.chaoxing.com&t=true&forbidotherlogin=0&validate=&doubleFactorLogin=0&independentId=0"
            req.httpBody = bodyStr.data(using: .utf8)

            let (loginData, _) = try await session.data(for: req)
            guard let json = try? JSONSerialization.jsonObject(with: loginData) as? [String: Any] else {
                return .error("学习通登录响应解析失败")
            }
            let ok = (json["status"] as? Bool) ?? false
            if !ok {
                let msg = (json["msg2"] as? String) ?? (json["msg"] as? String) ?? "账号或密码错误"
                return .error("学习通登录失败：\(msg)")
            }

            // Save credentials on success
            SessionStore.shared.chaoxingPhone = p
            SessionStore.shared.chaoxingPassword = pw

            // 2. Fetch course list
            guard let listURL = URL(string: "https://mooc2-ans.chaoxing.com/mooc2-ans/visit/courselistdata") else {
                return .error("课程列表地址异常")
            }
            var listReq = URLRequest(url: listURL)
            listReq.httpMethod = "POST"
            listReq.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            listReq.setValue(desktopUA, forHTTPHeaderField: "User-Agent")
            listReq.setValue("https://mooc2-ans.chaoxing.com/mooc2-ans/visit/interaction", forHTTPHeaderField: "Referer")
            listReq.httpBody = "courseType=1&courseFolderId=0&query=&superstarClass=&pageHeader=0".data(using: .utf8)

            let (listData, _) = try await session.data(for: listReq)
            let listHtml = String(data: listData, encoding: .utf8) ?? ""
            let courseLinks = extractCourseWorkLinks(listHtml)
            if courseLinks.isEmpty {
                return .success([])
            }

            // 3. Concurrently scan courses for unfinished homework
            let homeworks = await withTaskGroup(of: [HomeworkItem].self) { group in
                for item in courseLinks.prefix(16) {
                    group.addTask {
                        await self.fetchCourseHomeworks(session: session, courseName: item.name, courseId: item.courseId, clazzId: item.clazzId, cpi: item.cpi)
                    }
                }
                var all: [HomeworkItem] = []
                for await batch in group { all.append(contentsOf: batch) }
                return all
            }
            return .success(homeworks)
        } catch {
            return .error("学习通同步失败：\(error.localizedDescription)")
        }
    }

    private func fetchCourseHomeworks(session: URLSession, courseName: String, courseId: String, clazzId: String, cpi: String) async -> [HomeworkItem] {
        guard let url = URL(string: "https://mooc1.chaoxing.com/mooc2/work/list?courseId=\(courseId)&classId=\(clazzId)&cpi=\(cpi)&ut=s") else { return [] }
        var req = URLRequest(url: url)
        req.setValue(desktopUA, forHTTPHeaderField: "User-Agent")
        guard let (data, _) = try? await session.data(for: req),
              let html = String(data: data, encoding: .utf8) else { return [] }

        var out: [HomeworkItem] = []
        let blocks = html.components(separatedBy: "<li")
        for b in blocks where b.contains("未交") || b.contains("待做") {
            let title = firstCapture(pattern: #"class="overHidden2[^"]*">([^<]+)<"#, in: b)
                ?? firstCapture(pattern: #"title="([^"]{2,60})""#, in: b)
                ?? ""
            let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleanTitle.isEmpty else { continue }
            let ddl = firstCapture(pattern: #"剩余([^<]+)<"#, in: b)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "待完成"
            let urgent = ddl.contains("小时") || ddl.contains("分钟")
            out.append(HomeworkItem(courseName: courseName, title: cleanTitle, deadlineText: ddl.hasPrefix("剩余") ? ddl : "剩余 \(ddl)", isUrgent: urgent))
        }
        return out
    }

    private func extractCourseWorkLinks(_ html: String) -> [(name: String, courseId: String, clazzId: String, cpi: String)] {
        var results: [(String, String, String, String)] = []
        let blocks = html.components(separatedBy: "course-info")
        for b in blocks.dropFirst() {
            guard let cid = firstCapture(pattern: #"courseid=(\d+)"#, in: b) ?? firstCapture(pattern: #"courseId=(\d+)"#, in: b),
                  let clz = firstCapture(pattern: #"clazzid=(\d+)"#, in: b) ?? firstCapture(pattern: #"classId=(\d+)"#, in: b) else { continue }
            let cpi = firstCapture(pattern: #"cpi=(\d+)"#, in: b) ?? "0"
            let name = firstCapture(pattern: #"title="([^"]{2,40})""#, in: b) ?? "学习通课程"
            results.append((name, cid, clz, cpi))
        }
        return results
    }

    private func aesEncryptBase64(_ plaintext: String) -> String? {
        guard let keyData = aesKey.data(using: .utf8),
              let data = plaintext.data(using: .utf8) else { return nil }
        let outLength = data.count + kCCBlockSizeAES128
        var outBytes = [UInt8](repeating: 0, count: outLength)
        var numBytesEncrypted: size_t = 0
        let status = keyData.withUnsafeBytes { keyPtr in
            data.withUnsafeBytes { dataPtr in
                CCCrypt(
                    CCOperation(kCCEncrypt),
                    CCAlgorithm(kCCAlgorithmAES),
                    CCOptions(kCCOptionPKCS7Padding),
                    keyPtr.baseAddress, kCCKeySizeAES128,
                    keyPtr.baseAddress,
                    dataPtr.baseAddress, data.count,
                    &outBytes, outLength,
                    &numBytesEncrypted
                )
            }
        }
        guard status == kCCSuccess else { return nil }
        return Data(outBytes.prefix(numBytesEncrypted)).base64EncodedString()
    }

    private func urlEncode(_ s: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return s.addingPercentEncoding(withAllowedCharacters: allowed) ?? s
    }

    private func firstCapture(pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              match.numberOfRanges > 1,
              let r = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[r])
    }
}
