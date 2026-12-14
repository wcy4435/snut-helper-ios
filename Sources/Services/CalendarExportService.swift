import EventKit
import Foundation

final class CalendarExportService {
    static let shared = CalendarExportService()
    private let store = EKEventStore()
    private init() {}

    func exportCourses(_ courses: [CourseItem], currentWeek: Int) async -> Result<Int, Error> {
        let granted: Bool
        if #available(iOS 17.0, *) {
            granted = (try? await store.requestWriteOnlyAccessToEvents()) ?? false
        } else {
            granted = await withCheckedContinuation { cont in
                store.requestAccess(to: .event) { ok, _ in cont.resume(returning: ok) }
            }
        }
        guard granted else {
            return .failure(NSError(domain: "SnutCal", code: 1, userInfo: [NSLocalizedDescriptionKey: "未授予系统日历写入权限"]))
        }

        guard let calendar = store.defaultCalendarForNewEvents else {
            return .failure(NSError(domain: "SnutCal", code: 2, userInfo: [NSLocalizedDescriptionKey: "未找到默认系统日历"]))
        }

        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let wd = cal.component(.weekday, from: today)
        let daysFromMonday = (wd == 1) ? 6 : (wd - 2)
        guard let thisMonday = cal.date(byAdding: .day, value: -daysFromMonday, to: today),
              let week1Monday = cal.date(byAdding: .day, value: -(currentWeek - 1) * 7, to: thisMonday) else {
            return .failure(NSError(domain: "SnutCal", code: 3, userInfo: [NSLocalizedDescriptionKey: "日期计算异常"]))
        }

        let startTimes: [Int: (Int, Int)] = [
            1: (8, 0), 2: (8, 55), 3: (10, 10), 4: (11, 5),
            5: (14, 0), 6: (14, 55), 7: (16, 10), 8: (17, 5),
            9: (19, 0), 10: (19, 55), 11: (20, 50), 12: (21, 40)
        ]

        var created = 0
        for course in courses {
            let weeksToExport = course.weeks.filter { $0 >= currentWeek }
            for w in weeksToExport {
                let offsetDays = (w - 1) * 7 + (course.dayOfWeek - 1)
                guard let dayDate = cal.date(byAdding: .day, value: offsetDays, to: week1Monday) else { continue }
                let (h, m) = startTimes[course.startSection] ?? (8, 0)
                guard let startDate = cal.date(bySettingHour: h, minute: m, second: 0, of: dayDate) else { continue }
                let durationMin = max(45, course.sectionCount * 50)
                let endDate = startDate.addingTimeInterval(TimeInterval(durationMin * 60))

                let event = EKEvent(eventStore: store)
                event.calendar = calendar
                event.title = course.name
                event.location = course.location
                event.notes = "任课教师：\(course.teacher) · 第\(w)周（陕理工助手导入）"
                event.startDate = startDate
                event.endDate = endDate
                event.addAlarm(EKAlarm(relativeOffset: -15 * 60))
                if (try? store.save(event, span: .thisEvent, commit: false)) != nil {
                    created += 1
                }
            }
        }
        try? store.commit()
        return .success(created)
    }
}
