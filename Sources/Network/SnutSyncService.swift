import Foundation

enum SnutSyncResult {
    case success(courses: [CourseItem], detectedWeek: Int?)
    case authExpired(String)
    case error(String)
}

/// Real Shuwei (树维) EAMS Timetable Sync & TaskActivity Parser ported from Android SnutSyncService.kt.
final class SnutSyncService {
    static let shared = SnutSyncService()
    private let desktopUA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"

    private init() {}

    func syncSchedule(cookies: String) async -> SnutSyncResult {
        let cleanCookies = cookies.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanCookies.isEmpty else {
            return .authExpired("请先登录陕西理工大学教务系统")
        }
        guard let entryURL = URL(string: "http://jwgl.snut.edu.cn/eams/courseTableForStd.action") else {
            return .error("教务地址异常")
        }

        do {
            var entryReq = URLRequest(url: entryURL)
            entryReq.setValue(cleanCookies, forHTTPHeaderField: "Cookie")
            entryReq.setValue(desktopUA, forHTTPHeaderField: "User-Agent")
            entryReq.timeoutInterval = 15

            let (entryData, entryResp) = try await URLSession.shared.data(for: entryReq)
            let entryHtml = String(data: entryData, encoding: .utf8) ?? ""
            let finalEntryUrl = entryResp.url?.absoluteString ?? ""
            if isLoginPage(url: finalEntryUrl, html: entryHtml) {
                return .authExpired("教务登录已过期，请重新登录")
            }

            // If page already contains TaskActivity, parse directly
            if entryHtml.contains("new TaskActivity(") {
                let parsed = parseShuweiScheduleHtml(entryHtml)
                if !parsed.isEmpty {
                    return .success(courses: parsed, detectedWeek: extractTeachingWeek(entryHtml))
                }
            }

            guard let ids = extractIds(entryHtml) else {
                return .error("未解析到学生课表 ID，请确认已成功进入教务首页")
            }
            let semesterId = extractSemesterId(entryHtml)

            // Respect Shuwei EAMS rate limit
            try await Task.sleep(nanoseconds: 1_500_000_000)

            guard let postURL = URL(string: "http://jwgl.snut.edu.cn/eams/courseTableForStd!courseTable.action") else {
                return .error("课表接口地址异常")
            }
            var formParts = [
                "ignoreHead=1",
                "setting.kind=std",
                "startWeek=",
                "ids=\(ids)"
            ]
            if let sem = semesterId, !sem.isEmpty {
                formParts.append("semester.id=\(sem)")
            }

            var tableReq = URLRequest(url: postURL)
            tableReq.httpMethod = "POST"
            tableReq.httpBody = formParts.joined(separator: "&").data(using: .utf8)
            tableReq.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            tableReq.setValue(cleanCookies, forHTTPHeaderField: "Cookie")
            tableReq.setValue(desktopUA, forHTTPHeaderField: "User-Agent")
            tableReq.setValue(entryURL.absoluteString, forHTTPHeaderField: "Referer")
            tableReq.timeoutInterval = 20

            let (tableData1, tableResp1) = try await URLSession.shared.data(for: tableReq)
            var tableHtml = String(data: tableData1, encoding: .utf8) ?? ""
            if isLoginPage(url: tableResp1.url?.absoluteString ?? "", html: tableHtml) {
                return .authExpired("教务登录已过期，请重新登录")
            }
            if tableHtml.contains("请不要过快点击") {
                try await Task.sleep(nanoseconds: 2_500_000_000)
                let (tableData2, _) = try await URLSession.shared.data(for: tableReq)
                tableHtml = String(data: tableData2, encoding: .utf8) ?? ""
            }

            let courses = parseShuweiScheduleHtml(tableHtml)
            if courses.isEmpty {
                return .error("已连接教务，但当前学期未解析到课程")
            }
            let week = extractTeachingWeek(entryHtml) ?? extractTeachingWeek(tableHtml)
            return .success(courses: courses, detectedWeek: week)
        } catch {
            return .error("教务同步失败：\(error.localizedDescription)")
        }
    }

    private func isLoginPage(url: String, html: String) -> Bool {
        let u = url.lowercased()
        if u.contains("authserver.snut.edu.cn") || u.contains("/eams/login") { return true }
        return html.contains("authserver/login") || html.contains("name=\"password\"")
    }

    private func extractIds(_ html: String) -> String? {
        let patterns = [
            #"bg\.form\.addInput\(form,"ids","(\d+)"\)"#,
            #"ids["']?\s*[:=]\s*["']?(\d{4,})"#
        ]
        for pat in patterns {
            if let m = firstCapture(pattern: pat, in: html) { return m }
        }
        return nil
    }

    private func extractSemesterId(_ html: String) -> String? {
        if let m = firstCapture(pattern: #"semester\.id["']?\s*[:=]\s*["']?(\d+)"#, in: html) { return m }
        if let m = firstCapture(pattern: #"option[^>]+selected[^>]+value=["'](\d+)["']"#, in: html) { return m }
        return nil
    }

    private func extractTeachingWeek(_ html: String) -> Int? {
        guard let m = firstCapture(pattern: #"第\s*(\d{1,2})\s*周"#, in: html),
              let w = Int(m), (1...25).contains(w) else { return nil }
        return w
    }

    /// Parses Shuwei `new TaskActivity(tId, tName, cId, cName, rId, rName, validWeeks)` + `index = day*unitCount+sec`
    func parseShuweiScheduleHtml(_ html: String) -> [CourseItem] {
        let unitCount = Int(firstCapture(pattern: #"unitCount\s*=\s*(\d+)"#, in: html) ?? "12") ?? 12
        var results: [CourseItem] = []
        var colorMap: [String: Int] = [:]

        var currentTeacher = ""
        var currentCourse = ""
        var currentRoom = ""
        var currentWeeksBits = ""
        var slots: [(day: Int, sec: Int)] = []

        func flushCurrent() {
            guard !currentCourse.isEmpty, !slots.isEmpty else {
                slots.removeAll()
                return
            }
            let weeks = parseWeeksBitmap(currentWeeksBits)
            let grouped = Dictionary(grouping: slots, by: { $0.day })
            let colorIdx: Int
            if let existing = colorMap[currentCourse] {
                colorIdx = existing
            } else {
                colorIdx = colorMap.count % 6
                colorMap[currentCourse] = colorIdx
            }

            for (dayIdx, daySlots) in grouped {
                let sortedSecs = Array(Set(daySlots.map { $0.sec })).sorted()
                var runStart = -1
                var runPrev = -1
                for s in sortedSecs {
                    if runStart == -1 {
                        runStart = s; runPrev = s
                    } else if s == runPrev + 1 {
                        runPrev = s
                    } else {
                        results.append(CourseItem(
                            name: cleanCourseName(currentCourse),
                            location: currentRoom.isEmpty ? "待定教室" : currentRoom,
                            teacher: currentTeacher.isEmpty ? "待定教师" : currentTeacher,
                            dayOfWeek: dayIdx + 1,
                            startSection: runStart + 1,
                            sectionCount: max(1, runPrev - runStart + 1),
                            weeks: weeks,
                            colorIndex: colorIdx
                        ))
                        runStart = s; runPrev = s
                    }
                }
                if runStart != -1 {
                    results.append(CourseItem(
                        name: cleanCourseName(currentCourse),
                        location: currentRoom.isEmpty ? "待定教室" : currentRoom,
                        teacher: currentTeacher.isEmpty ? "待定教师" : currentTeacher,
                        dayOfWeek: dayIdx + 1,
                        startSection: runStart + 1,
                        sectionCount: max(1, runPrev - runStart + 1),
                        weeks: weeks,
                        colorIndex: colorIdx
                    ))
                }
            }
            slots.removeAll()
        }

        let lines = html.components(separatedBy: .newlines)
        for line in lines {
            if let args = extractTaskActivityArgs(line), args.count >= 7 {
                flushCurrent()
                currentTeacher = unquoteJs(args[1])
                currentCourse = unquoteJs(args[3])
                currentRoom = unquoteJs(args[5])
                currentWeeksBits = unquoteJs(args[6])
                continue
            }
            if let m = matchIndex(line) {
                if m.sec < unitCount {
                    slots.append((day: m.day, sec: m.sec))
                }
            }
        }
        flushCurrent()
        return results
    }

    private func extractTaskActivityArgs(_ line: String) -> [String]? {
        guard let range = line.range(of: "new TaskActivity(") else { return nil }
        let tail = String(line[range.upperBound...])
        var args: [String] = []
        var cur = ""
        var inQuote: Character? = nil
        var escaped = false
        for ch in tail {
            if escaped { cur.append(ch); escaped = false; continue }
            if ch == "\\" { cur.append(ch); escaped = true; continue }
            if let q = inQuote {
                cur.append(ch)
                if ch == q { inQuote = nil }
            } else {
                if ch == "\"" || ch == "'" { inQuote = ch; cur.append(ch) }
                else if ch == "," { args.append(cur.trimmingCharacters(in: .whitespaces)); cur = "" }
                else if ch == ")" { args.append(cur.trimmingCharacters(in: .whitespaces)); break }
                else { cur.append(ch) }
            }
        }
        return args.count >= 7 ? args : nil
    }

    private func unquoteJs(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespaces)
        if (s.hasPrefix("\"") && s.hasSuffix("\"")) || (s.hasPrefix("'") && s.hasSuffix("'")) {
            s = String(s.dropFirst().dropLast())
        }
        return s.replacingOccurrences(of: "\\\"", with: "\"").trimmingCharacters(in: .whitespaces)
    }

    private func cleanCourseName(_ raw: String) -> String {
        if let idx = raw.firstIndex(of: "(") {
            let head = String(raw[..<idx]).trimmingCharacters(in: .whitespaces)
            if !head.isEmpty { return head }
        }
        return raw
    }

    private func parseWeeksBitmap(_ bits: String) -> [Int] {
        var out: [Int] = []
        for (idx, ch) in bits.enumerated() where ch == "1" {
            if idx >= 1 && idx <= 25 { out.append(idx) }
        }
        return out.isEmpty ? Array(1...16) : out
    }

    private func matchIndex(_ line: String) -> (day: Int, sec: Int)? {
        guard let regex = try? NSRegularExpression(pattern: #"index\s*=\s*(\d+)\s*\*\s*unitCount\s*\+\s*(\d+)"#),
              let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)),
              let r1 = Range(match.range(at: 1), in: line),
              let r2 = Range(match.range(at: 2), in: line),
              let d = Int(line[r1]), let s = Int(line[r2]) else { return nil }
        return (d, s)
    }

    private func firstCapture(pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              match.numberOfRanges > 1,
              let r = Range(match.range(at: 1), in: text) else { return nil }
        return String(text[r])
    }

    // MARK: - Real Exams & Grades Sync

    func syncExams(cookies: String) async -> [ExamItem] {
        guard !cookies.isEmpty,
              let url = URL(string: "http://jwgl.snut.edu.cn/eams/stdExamTable!examTable.action") else { return [] }
        var req = URLRequest(url: url)
        req.setValue(cookies, forHTTPHeaderField: "Cookie")
        req.setValue(desktopUA, forHTTPHeaderField: "User-Agent")
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let html = String(data: data, encoding: .utf8) else { return [] }
        return parseHtmlTableRows(html).compactMap { cols in
            guard cols.count >= 6 else { return nil }
            let name = cols[1]
            let time = "\(cols[2]) \(cols[3])".trimmingCharacters(in: .whitespaces)
            let room = cols[4]
            let seat = cols[5]
            guard !name.isEmpty, !name.contains("课程") else { return nil }
            return ExamItem(courseName: name, timeText: time, location: room, seatNumber: seat)
        }
    }

    func syncGrades(cookies: String) async -> [GradeItem] {
        guard !cookies.isEmpty,
              let url = URL(string: "http://jwgl.snut.edu.cn/eams/teach/grade/course/person!historyCourseGrade.action?projectType=MAJOR") else { return [] }
        var req = URLRequest(url: url)
        req.setValue(cookies, forHTTPHeaderField: "Cookie")
        req.setValue(desktopUA, forHTTPHeaderField: "User-Agent")
        guard let (data, _) = try? await URLSession.shared.data(for: req),
              let html = String(data: data, encoding: .utf8) else { return [] }
        return parseHtmlTableRows(html).compactMap { cols in
            guard cols.count >= 8 else { return nil }
            let sem = cols[0]
            let name = cols[3]
            guard !name.isEmpty, !name.contains("课程名称") else { return nil }
            let credit = Double(cols[5]) ?? 0
            let score = cols[cols.count - 2]
            let gpa = Double(cols[cols.count - 1]) ?? 0
            return GradeItem(semester: sem, courseName: name, credit: credit, score: score, gpa: gpa)
        }
    }

    private func parseHtmlTableRows(_ html: String) -> [[String]] {
        var rows: [[String]] = []
        let trParts = html.components(separatedBy: "<tr")
        for tr in trParts.dropFirst() {
            let tdParts = tr.components(separatedBy: "<td")
            var cols: [String] = []
            for td in tdParts.dropFirst() {
                if let gt = td.firstIndex(of: ">") {
                    let after = String(td[td.index(after: gt)...])
                    let raw = after.components(separatedBy: "</td>").first ?? ""
                    let stripped = raw.replacingOccurrences(of: #"<[^>]+>"#, with: "", options: .regularExpression)
                        .replacingOccurrences(of: "&nbsp;", with: " ")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    cols.append(stripped)
                }
            }
            if !cols.isEmpty { rows.append(cols) }
        }
        return rows
    }
}
