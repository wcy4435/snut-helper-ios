import Foundation
import SwiftUI

@MainActor
final class AppViewModel: ObservableObject {
    @Published var currentWeek: Int
    @Published var skin: AppSkin
    @Published var darkModePreference: Int
    @Published var loginMode: LoginMode
    @Published var studentId: String
    @Published var hasCasSession: Bool
    @Published var weather: WeatherInfo?
    @Published var isSyncing: Bool = false
    @Published var syncMessage: String?

    @Published var courses: [CourseItem]
    @Published var homeworks: [HomeworkItem]
    @Published var todos: [TodoItem]
    @Published var exams: [ExamItem]
    @Published var grades: [GradeItem]

    private let store = SessionStore.shared

    init() {
        self.currentWeek = store.currentWeek
        self.skin = store.skin
        self.darkModePreference = store.darkModePreference
        self.loginMode = store.loginMode
        self.studentId = store.studentId
        self.hasCasSession = store.casCookies.contains("CASTGC") || !store.snutCookies.isEmpty

        self.courses = store.loadCodable([CourseItem].self, key: "courses") ?? Self.sampleCourses
        self.homeworks = store.loadCodable([HomeworkItem].self, key: "homeworks") ?? Self.sampleHomeworks
        self.todos = store.loadCodable([TodoItem].self, key: "todos") ?? Self.sampleTodos
        self.exams = store.loadCodable([ExamItem].self, key: "exams") ?? Self.sampleExams
        self.grades = store.loadCodable([GradeItem].self, key: "grades") ?? Self.sampleGrades

        Task { await loadWeather() }
    }

    var preferredColorScheme: ColorScheme? {
        switch darkModePreference {
        case 1: return .light
        case 2: return .dark
        default: return nil
        }
    }

    func loadWeather() async {
        if let w = await WeatherService.shared.fetchHantaiWeather() {
            self.weather = w
        }
    }

    func setWeek(_ week: Int) {
        currentWeek = min(max(week, 1), 25)
        store.currentWeek = currentWeek
    }

    func setSkin(_ newSkin: AppSkin) {
        skin = newSkin
        store.skin = newSkin
    }

    func setDarkMode(_ pref: Int) {
        darkModePreference = pref
        store.darkModePreference = pref
    }

    func setLoginMode(_ mode: LoginMode) {
        loginMode = mode
        store.loginMode = mode
    }

    // MARK: - Course CRUD

    func addCourse(_ course: CourseItem) {
        courses.append(course)
        store.saveCodable(courses, key: "courses")
    }

    func updateCourse(_ course: CourseItem) {
        guard let idx = courses.firstIndex(where: { $0.id == course.id }) else { return }
        courses[idx] = course
        store.saveCodable(courses, key: "courses")
    }

    func deleteCourse(_ id: UUID) {
        courses.removeAll { $0.id == id }
        store.saveCodable(courses, key: "courses")
    }

    // MARK: - Real SNUT Schedule Sync

    func syncSnutSchedule() async -> Bool {
        isSyncing = true
        syncMessage = "正在同步教务课表..."
        let cookieStr = store.snutCookies.isEmpty ? store.casCookies : store.snutCookies
        let res = await SnutSyncService.shared.syncSchedule(cookies: cookieStr)
        isSyncing = false
        switch res {
        case .success(let fetched, let detectedWeek):
            self.courses = fetched
            store.saveCodable(fetched, key: "courses")
            if let w = detectedWeek {
                self.setWeek(w)
            }
            self.syncMessage = "已同步 \(fetched.count) 门课程"
            return true
        case .authExpired(let msg):
            self.syncMessage = msg
            return false
        case .error(let msg):
            self.syncMessage = msg
            return true
        }
    }

    func syncExamsAndGrades() async {
        isSyncing = true
        syncMessage = "正在同步考场与成绩..."
        let cookieStr = store.snutCookies.isEmpty ? store.casCookies : store.snutCookies
        let fetchedExams = await SnutSyncService.shared.syncExams(cookies: cookieStr)
        let fetchedGrades = await SnutSyncService.shared.syncGrades(cookies: cookieStr)
        isSyncing = false
        if !fetchedExams.isEmpty {
            self.exams = fetchedExams
            store.saveCodable(fetchedExams, key: "exams")
        }
        if !fetchedGrades.isEmpty {
            self.grades = fetchedGrades
            store.saveCodable(fetchedGrades, key: "grades")
        }
        syncMessage = (fetchedExams.isEmpty && fetchedGrades.isEmpty)
            ? "未获取到新考场/成绩（请先在课表页登录教务）"
            : "已更新 \(fetchedExams.count) 场考试、\(fetchedGrades.count) 门成绩"
    }

    func syncChaoxing(phone: String, password: String) async -> String? {
        isSyncing = true
        let res = await ChaoxingSyncService.shared.loginAndSync(phone: phone, password: password)
        isSyncing = false
        switch res {
        case .success(let list):
            self.homeworks = list
            store.saveCodable(list, key: "homeworks")
            self.syncMessage = "学习通已同步，共 \(list.count) 项待交作业"
            return nil
        case .error(let err):
            return err
        }
    }

    func exportScheduleToCalendar() async {
        let res = await CalendarExportService.shared.exportCourses(courses, currentWeek: currentWeek)
        switch res {
        case .success(let count):
            syncMessage = "已导出 \(count) 节课程到 iPhone 系统日历"
        case .failure(let err):
            syncMessage = err.localizedDescription
        }
    }

    // MARK: - Real Next Class Calculation

    var todayWeekday: Int {
        let wd = Calendar.current.component(.weekday, from: Date())
        return wd == 1 ? 7 : wd - 1
    }

    var todayRemainingCourses: [CourseItem] {
        let nowMin = {
            let c = Calendar.current.dateComponents([.hour, .minute], from: Date())
            return (c.hour ?? 0) * 60 + (c.minute ?? 0)
        }()
        let endMinutes: [Int: Int] = [
            1: 8*60+45, 2: 9*60+40, 3: 10*60+55, 4: 11*60+50,
            5: 14*60+45, 6: 15*60+40, 7: 16*60+55, 8: 17*60+50,
            9: 19*60+45, 10: 20*60+40, 11: 21*60+35, 12: 22*60+25
        ]
        return courses
            .filter { $0.dayOfWeek == todayWeekday && $0.isActive(in: currentWeek) }
            .filter {
                let endSec = min(12, $0.startSection + $0.sectionCount - 1)
                return (endMinutes[endSec] ?? 1440) > nowMin
            }
            .sorted { $0.startSection < $1.startSection }
    }

    // MARK: - Todos

    func addTodo(title: String, note: String = "", dueDate: Date? = nil) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let item = TodoItem(title: trimmed, note: note, dueDate: dueDate)
        todos.insert(item, at: 0)
        store.saveCodable(todos, key: "todos")
        if dueDate != nil {
            NotificationManager.shared.requestAuthorization()
            NotificationManager.shared.scheduleTodoReminder(todo: item)
        }
    }

    func toggleTodo(_ id: UUID) {
        guard let idx = todos.firstIndex(where: { $0.id == id }) else { return }
        todos[idx].isDone.toggle()
        if todos[idx].isDone {
            NotificationManager.shared.cancelTodoReminder(id: id)
        }
        store.saveCodable(todos, key: "todos")
    }

    func deleteTodos(ids: Set<UUID>) {
        for id in ids { NotificationManager.shared.cancelTodoReminder(id: id) }
        todos.removeAll { ids.contains($0.id) }
        store.saveCodable(todos, key: "todos")
    }

    func deleteTodos(at offsets: IndexSet) {
        todos.remove(atOffsets: offsets)
        store.saveCodable(todos, key: "todos")
    }

    func refreshCasSessionState() {
        hasCasSession = store.casCookies.contains("CASTGC") || !store.snutCookies.isEmpty
    }

    var weightedGPA: Double {
        let totalCredits = grades.reduce(0.0) { $0 + $1.credit }
        guard totalCredits > 0 else { return 0 }
        let weighted = grades.reduce(0.0) { $0 + $1.credit * $1.gpa }
        return weighted / totalCredits
    }

    static let sampleCourses: [CourseItem] = [
        CourseItem(name: "高等数学", location: "2-301", teacher: "张老师", dayOfWeek: 1, startSection: 1, sectionCount: 2, weeks: Array(1...16), colorIndex: 0),
        CourseItem(name: "大学英语", location: "外语楼302", teacher: "李老师", dayOfWeek: 2, startSection: 1, sectionCount: 2, weeks: Array(1...16), colorIndex: 1),
        CourseItem(name: "数据结构", location: "计科楼201", teacher: "王老师", dayOfWeek: 3, startSection: 1, sectionCount: 2, weeks: Array(1...16), colorIndex: 2),
        CourseItem(name: "概率论与数理统计", location: "博远楼204", teacher: "赵老师", dayOfWeek: 3, startSection: 5, sectionCount: 2, weeks: Array(1...16), colorIndex: 4),
        CourseItem(name: "马克思主义原理", location: "东阶101", teacher: "陈老师", dayOfWeek: 3, startSection: 7, sectionCount: 2, weeks: Array(1...16), colorIndex: 3),
        CourseItem(name: "Python 程序设计", location: "实验楼405", teacher: "刘老师", dayOfWeek: 4, startSection: 5, sectionCount: 2, weeks: Array(1...16), colorIndex: 1),
        CourseItem(name: "线性代数", location: "3-105", teacher: "周老师", dayOfWeek: 1, startSection: 5, sectionCount: 2, weeks: Array(1...16), colorIndex: 5),
        CourseItem(name: "体育", location: "田径场", teacher: "孙老师", dayOfWeek: 5, startSection: 1, sectionCount: 2, weeks: Array(1...16), colorIndex: 3)
    ]

    static let sampleHomeworks: [HomeworkItem] = [
        HomeworkItem(courseName: "概率论与数理统计", title: "第 4 章综合作业", deadlineText: "距截止 18 小时", isUrgent: true),
        HomeworkItem(courseName: "数据结构", title: "二叉树遍历实验报告", deadlineText: "距截止 3 天", isUrgent: false)
    ]

    static let sampleTodos: [TodoItem] = [
        TodoItem(title: "取菜鸟驿站快递", note: "南区菜鸟驿站", dueDate: Date().addingTimeInterval(3600 * 5), isDone: false),
        TodoItem(title: "交实验报告纸质版", note: "博远楼 204 课前交", dueDate: nil, isDone: true)
    ]

    static let sampleExams: [ExamItem] = [
        ExamItem(courseName: "概率论与数理统计", timeText: "12-28 09:00-11:00", location: "博远楼 305", seatNumber: "18 号"),
        ExamItem(courseName: "数据结构", timeText: "12-30 14:30-16:30", location: "计科楼 201", seatNumber: "09 号")
    ]

    static let sampleGrades: [GradeItem] = [
        GradeItem(semester: "2026-2027-1", courseName: "概率论与数理统计", credit: 3.0, score: "92", gpa: 4.2),
        GradeItem(semester: "2026-2027-1", courseName: "数据结构", credit: 4.0, score: "89", gpa: 3.9),
        GradeItem(semester: "2026-2027-1", courseName: "大学英语 III", credit: 2.0, score: "86", gpa: 3.6)
    ]
}
