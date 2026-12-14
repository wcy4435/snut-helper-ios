import SwiftUI
import WebKit

struct ScheduleView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var selectedCourse: CourseItem?
    @State private var editingCourse: CourseItem?
    @State private var showAddCourse = false
    @State private var showLoginSheet = false
    @State private var showWeekend = false

    private let allDays = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
    private let sectionHeight: CGFloat = 52
    private let sectionStarts: [Int: String] = [
        1: "08:00", 2: "08:55", 3: "10:10", 4: "11:05",
        5: "14:00", 6: "14:55", 7: "16:10", 8: "17:05",
        9: "19:00", 10: "19:55", 11: "20:50", 12: "21:40"
    ]
    private let palette: [(bg: Color, fg: Color)] = [
        (Color(red: 0.90, green: 0.94, blue: 1.0), Color(red: 0.11, green: 0.31, blue: 0.85)),
        (Color(red: 0.88, green: 0.97, blue: 0.95), Color(red: 0.06, green: 0.46, blue: 0.43)),
        (Color(red: 0.94, green: 0.91, blue: 1.0), Color(red: 0.43, green: 0.16, blue: 0.85)),
        (Color(red: 0.99, green: 0.94, blue: 0.87), Color(red: 0.71, green: 0.33, blue: 0.04)),
        (Color(red: 0.99, green: 0.91, blue: 0.95), Color(red: 0.75, green: 0.09, blue: 0.36)),
        (Color(red: 0.89, green: 0.97, blue: 0.91), Color(red: 0.08, green: 0.50, blue: 0.24))
    ]

    private var visibleDays: [Int] { showWeekend ? [1, 2, 3, 4, 5, 6, 7] : [1, 2, 3, 4, 5] }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 12) {
                // Header
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            Text("第 \(vm.currentWeek) 周")
                                .font(.system(size: 27, weight: .black, design: .rounded))
                            HStack(spacing: 4) {
                                Button {
                                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                        vm.setWeek(vm.currentWeek - 1)
                                    }
                                } label: {
                                    Image(systemName: "chevron.left")
                                        .font(.caption.bold())
                                        .frame(width: 26, height: 26)
                                        .background(.ultraThinMaterial, in: Circle())
                                }
                                Button {
                                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                        vm.setWeek(vm.currentWeek + 1)
                                    }
                                } label: {
                                    Image(systemName: "chevron.right")
                                        .font(.caption.bold())
                                        .frame(width: 26, height: 26)
                                        .background(.ultraThinMaterial, in: Circle())
                                }
                            }
                        }
                        if let w = vm.weather {
                            Text("\(w.emoji) \(w.location) \(w.temperatureC)° \(w.conditionText) · \(w.lowC)°~\(w.highC)°")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        } else {
                            Text("陕西理工大学 · 汉台")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    HStack(spacing: 6) {
                        Button {
                            Task { await vm.exportScheduleToCalendar() }
                        } label: {
                            Image(systemName: "calendar.badge.plus")
                                .font(.subheadline.bold())
                                .frame(width: 32, height: 32)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            showAddCourse = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.subheadline.bold())
                                .frame(width: 32, height: 32)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .buttonStyle(.plain)

                        Button {
                            Task {
                                let ok = await vm.syncSnutSchedule()
                                if !ok { showLoginSheet = true }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                if vm.isSyncing {
                                    ProgressView().scaleEffect(0.75)
                                } else {
                                    Image(systemName: "arrow.triangle.2.circlepath")
                                        .font(.caption.bold())
                                }
                                Text("同步")
                                    .font(.caption.bold())
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 8)
                            .background(vm.skin.accentColor, in: Capsule())
                            .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                        .disabled(vm.isSyncing)
                    }
                }
                .padding(.top, 6)

                if let msg = vm.syncMessage {
                    HStack {
                        Text(msg).font(.caption.bold())
                        Spacer()
                        Button("关闭") { vm.syncMessage = nil }.font(.caption2.bold())
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(vm.skin.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(vm.skin.accentColor)
                }

                // Real Next-Class Card
                let remaining = vm.todayRemainingCourses
                GlassCard(cornerRadius: 18, padding: 13) {
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(remaining.isEmpty ? Color.green : vm.skin.accentColor)
                            .frame(width: 4, height: 36)
                        if let next = remaining.first {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("下节 · \(next.name)")
                                    .font(.subheadline.bold())
                                Text("\(next.location) · \(next.timeText)")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(vm.skin.accentColor)
                            }
                            Spacer()
                            Text("今日剩 \(remaining.count) 节")
                                .font(.caption2.bold())
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(vm.skin.accentColor.opacity(0.14), in: Capsule())
                                .foregroundStyle(vm.skin.accentColor)
                        } else {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("今日课程已全部结束")
                                    .font(.subheadline.bold())
                                Text("好好休息，点击右上角「+」可手动添课或调课")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                    }
                }

                // Full 12-Section Proportional Timetable Grid
                GlassCard(cornerRadius: 22, padding: 10) {
                    VStack(spacing: 6) {
                        // Weekday Header + Weekend Toggle
                        HStack(spacing: 4) {
                            Button {
                                withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                                    showWeekend.toggle()
                                }
                            } label: {
                                Text(showWeekend ? "7天" : "5天")
                                    .font(.system(size: 10, weight: .bold))
                                    .frame(width: 34, height: 24)
                                    .background(vm.skin.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 7))
                                    .foregroundStyle(vm.skin.accentColor)
                            }
                            .buttonStyle(.plain)

                            ForEach(visibleDays, id: \.self) { day in
                                let isToday = day == vm.todayWeekday
                                Text(allDays[day - 1])
                                    .font(.system(size: 11, weight: .bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 5)
                                    .background(isToday ? vm.skin.accentColor : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                                    .foregroundStyle(isToday ? .white : .secondary)
                            }
                        }

                        // 12-Section Proportional Canvas
                        HStack(alignment: .top, spacing: 4) {
                            // Left Section Time Column (1..12)
                            VStack(spacing: 0) {
                                ForEach(1...12, id: \.self) { sec in
                                    VStack(spacing: 1) {
                                        Text("\(sec)")
                                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                        Text(sectionStarts[sec] ?? "")
                                            .font(.system(size: 8))
                                            .foregroundStyle(.secondary)
                                    }
                                    .frame(width: 34, height: sectionHeight)
                                }
                            }

                            // Day Columns
                            ForEach(visibleDays, id: \.self) { day in
                                let dayCourses = vm.courses.filter { $0.dayOfWeek == day && $0.isActive(in: vm.currentWeek) }
                                ZStack(alignment: .topLeading) {
                                    // Subtle grid slots
                                    VStack(spacing: 0) {
                                        ForEach(1...12, id: \.self) { _ in
                                            Rectangle()
                                                .fill(Color.clear)
                                                .frame(height: sectionHeight)
                                                .overlay(alignment: .bottom) {
                                                    Divider().opacity(0.35)
                                                }
                                        }
                                    }

                                    // Positioned Course Cards
                                    ForEach(dayCourses) { course in
                                        let style = palette[course.colorIndex % palette.count]
                                        let topY = CGFloat(max(0, course.startSection - 1)) * sectionHeight + 2
                                        let cardH = max(sectionHeight - 4, CGFloat(max(1, course.sectionCount)) * sectionHeight - 4)
                                        Button { selectedCourse = course } label: {
                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(course.name)
                                                    .font(.system(size: showWeekend ? 9 : 10.5, weight: .bold))
                                                    .lineLimit(course.sectionCount >= 2 ? 3 : 1)
                                                    .multilineTextAlignment(.leading)
                                                Spacer(minLength: 0)
                                                Text(course.location)
                                                    .font(.system(size: showWeekend ? 7.5 : 8.5, weight: .semibold))
                                                    .lineLimit(1)
                                                    .padding(.horizontal, 4)
                                                    .padding(.vertical, 1.5)
                                                    .background(.white.opacity(0.8), in: RoundedRectangle(cornerRadius: 4))
                                            }
                                            .foregroundStyle(style.fg)
                                            .padding(5)
                                            .frame(maxWidth: .infinity, minHeight: cardH, maxHeight: cardH, alignment: .topLeading)
                                            .background(style.bg, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                        }
                                        .buttonStyle(.plain)
                                        .offset(y: topY)
                                    }
                                }
                                .frame(maxWidth: .infinity, height: sectionHeight * 12)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 96)
        }
        .sheet(item: $selectedCourse) { course in
            CourseDetailSheet(
                course: course,
                currentWeek: vm.currentWeek,
                accent: vm.skin.accentColor,
                onEdit: {
                    selectedCourse = nil
                    editingCourse = course
                },
                onDelete: {
                    vm.deleteCourse(course.id)
                    selectedCourse = nil
                }
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showAddCourse) {
            CourseEditorSheet(existing: nil) { newCourse in
                vm.addCourse(newCourse)
            }
        }
        .sheet(item: $editingCourse) { course in
            CourseEditorSheet(existing: course) { updated in
                vm.updateCourse(updated)
            }
        }
        .sheet(isPresented: $showLoginSheet, onDismiss: {
            Task {
                let captured = await SnutCasAuthService.shared.captureCookiesFromWebView()
                vm.refreshCasSessionState()
                if captured {
                    _ = await vm.syncSnutSchedule()
                }
            }
        }) {
            SnutLoginWebSheet()
        }
    }
}

private struct CourseDetailSheet: View {
    let course: CourseItem
    let currentWeek: Int
    let accent: Color
    let onEdit: () -> Void
    let onDelete: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 11) {
                            Text(course.name).font(.title3.bold())
                            Divider()
                            Label(course.location, systemImage: "mappin.and.ellipse")
                            Label(course.teacher, systemImage: "person.fill")
                            Label(course.timeText, systemImage: "clock.fill")
                        }
                        .font(.subheadline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    GlassCard {
                        let done = course.completedWeeksCount(currentWeek: currentWeek)
                        let total = max(course.weeks.count, 1)
                        let left = course.remainingWeeksCount(currentWeek: currentWeek)
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("结课进度").font(.headline)
                                Spacer()
                                Text(left == 0 ? "已结课" : "还剩 \(left) 周结课")
                                    .font(.caption.bold())
                                    .foregroundStyle(accent)
                            }
                            ProgressView(value: Double(done), total: Double(total))
                                .tint(accent)
                            Text("已上 \(done) / 共 \(total) 周")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    HStack(spacing: 12) {
                        Button(action: onEdit) {
                            Label("编辑 / 调课", systemImage: "pencil")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(accent)

                        Button(role: .destructive, action: onDelete) {
                            Label("删除课程", systemImage: "trash")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding()
            }
            .navigationTitle("课程详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}

private struct CourseEditorSheet: View {
    let existing: CourseItem?
    let onSave: (CourseItem) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var name: String = ""
    @State private var location: String = ""
    @State private var teacher: String = ""
    @State private var dayOfWeek: Int = 1
    @State private var startSection: Int = 1
    @State private var sectionCount: Int = 2
    @State private var startWeek: Int = 1
    @State private var endWeek: Int = 16
    @State private var weekFilter: Int = 0 // 0=all, 1=odd, 2=even
    @State private var colorIndex: Int = 0

    var body: some View {
        NavigationStack {
            Form {
                Section("基本信息") {
                    TextField("课程名称", text: $name)
                    TextField("上课教室（如 博远楼 204）", text: $location)
                    TextField("任课教师", text: $teacher)
                }
                Section("时间与节次") {
                    Picker("星期", selection: $dayOfWeek) {
                        ForEach(1...7, id: \.self) { d in
                            Text(["周一","周二","周三","周四","周五","周六","周日"][d - 1]).tag(d)
                        }
                    }
                    Stepper("开始节次：第 \(startSection) 节", value: $startSection, in: 1...12)
                    Stepper("持续节数：\(sectionCount) 节", value: $sectionCount, in: 1...4)
                }
                Section("周次范围") {
                    Stepper("起始周：第 \(startWeek) 周", value: $startWeek, in: 1...25)
                    Stepper("结束周：第 \(endWeek) 周", value: $endWeek, in: startWeek...25)
                    Picker("单双周", selection: $weekFilter) {
                        Text("全部周").tag(0)
                        Text("仅单周").tag(1)
                        Text("仅双周").tag(2)
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle(existing == nil ? "添加课程" : "编辑 / 调课")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        let rawWeeks = Array(startWeek...max(startWeek, endWeek))
                        let filtered = rawWeeks.filter { w in
                            if weekFilter == 1 { return w % 2 == 1 }
                            if weekFilter == 2 { return w % 2 == 0 }
                            return true
                        }
                        let item = CourseItem(
                            id: existing?.id ?? UUID(),
                            name: name.trimmingCharacters(in: .whitespaces),
                            location: location.isEmpty ? "待定教室" : location,
                            teacher: teacher.isEmpty ? "待定教师" : teacher,
                            dayOfWeek: dayOfWeek,
                            startSection: startSection,
                            sectionCount: sectionCount,
                            weeks: filtered.isEmpty ? rawWeeks : filtered,
                            colorIndex: existing?.colorIndex ?? Int.random(in: 0..<6)
                        )
                        onSave(item)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let c = existing {
                    name = c.name
                    location = c.location
                    teacher = c.teacher
                    dayOfWeek = c.dayOfWeek
                    startSection = c.startSection
                    sectionCount = c.sectionCount
                    startWeek = c.weeks.min() ?? 1
                    endWeek = c.weeks.max() ?? 16
                    colorIndex = c.colorIndex
                }
            }
        }
    }
}

private struct SnutLoginWebSheet: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            LoginWebViewRepresentable(url: SnutCasAuthService.casLoginURL)
                .navigationTitle("登录陕西理工大学教务")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { Button("取消") { dismiss() } }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("完成并同步") { dismiss() }.bold()
                    }
                }
        }
    }
}

private struct LoginWebViewRepresentable: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.load(URLRequest(url: url))
        return wv
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
