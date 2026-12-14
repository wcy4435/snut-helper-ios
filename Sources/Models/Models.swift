import Foundation
import SwiftUI

enum LoginMode: String, Codable, CaseIterable, Identifiable {
    case cas = "cas"
    case eams = "eams"
    case sms = "sms"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cas: return "统一身份认证"
        case .eams: return "教务直连"
        case .sms: return "手机验证码"
        }
    }

    var badge: String {
        switch self {
        case .cas: return "7天免登工具页"
        case .eams: return "无需重登"
        case .sms: return "短信免密"
        }
    }
}

enum AppSkin: String, Codable, CaseIterable, Identifiable {
    case ocean, emerald, lavender, sakura, amber, slate

    var id: String { rawValue }

    var name: String {
        switch self {
        case .ocean: return "蔚蓝"
        case .emerald: return "翠绿"
        case .lavender: return "薰衣草"
        case .sakura: return "樱粉"
        case .amber: return "暖橙"
        case .slate: return "极简灰"
        }
    }

    var accentColor: Color {
        switch self {
        case .ocean: return Color(red: 0.0, green: 0.44, blue: 0.89)
        case .emerald: return Color(red: 0.09, green: 0.64, blue: 0.29)
        case .lavender: return Color(red: 0.49, green: 0.23, blue: 0.93)
        case .sakura: return Color(red: 0.93, green: 0.28, blue: 0.60)
        case .amber: return Color(red: 0.92, green: 0.35, blue: 0.05)
        case .slate: return Color(red: 0.20, green: 0.25, blue: 0.33)
        }
    }
}

struct CourseItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var location: String
    var teacher: String
    var dayOfWeek: Int       // 1 = Mon ... 7 = Sun
    var startSection: Int    // 1..12
    var sectionCount: Int    // usually 2
    var weeks: [Int]         // e.g. [1,2,...,16]
    var colorIndex: Int = 0

    func isActive(in week: Int) -> Bool {
        weeks.isEmpty || weeks.contains(week)
    }

    func completedWeeksCount(currentWeek: Int) -> Int {
        weeks.filter { $0 <= currentWeek }.count
    }

    func remainingWeeksCount(currentWeek: Int) -> Int {
        weeks.filter { $0 > currentWeek }.count
    }

    var timeText: String {
        let starts = [
            1: "08:00", 2: "08:55", 3: "10:10", 4: "11:05",
            5: "14:00", 6: "14:55", 7: "16:10", 8: "17:05",
            9: "19:00", 10: "19:55", 11: "20:50", 12: "21:40"
        ]
        let s = starts[startSection] ?? "08:00"
        return "\(s) · 第\(startSection)-\(startSection + sectionCount - 1)节"
    }
}

struct HomeworkItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var courseName: String
    var title: String
    var deadlineText: String
    var isUrgent: Bool = false
}

struct TodoItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var note: String = ""
    var dueDate: Date?
    var isDone: Bool = false
    var createdAt: Date = Date()
}

struct ExamItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var courseName: String
    var timeText: String
    var location: String
    var seatNumber: String
}

struct GradeItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var semester: String
    var courseName: String
    var credit: Double
    var score: String
    var gpa: Double
}
