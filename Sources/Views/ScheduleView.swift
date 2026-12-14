import SwiftUI

struct ScheduleView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var selectedCourse: CourseItem?
    @State private var showWeekend = false

    private let allDays = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
    private let sectionRows: [(start: Int, label: String, time: String)] = [
        (1, "1-2", "08:00"),
        (3, "3-4", "10:10"),
        (5, "5-6", "14:00"),
        (7, "7-8", "16:10"),
        (9, "9-10", "19:00")
    ]
    private let palette: [(bg: Color, fg: Color)] = [
        (Color(red: 0.90, green: 0.94, blue: 1.0), Color(red: 0.11, green: 0.31, blue: 0.85)),
        (Color(red: 0.88, green: 0.97, blue: 0.95), Color(red: 0.06, green: 0.46, blue: 0.43)),
        (Color(red: 0.94, green: 0.91, blue: 1.0), Color(red: 0.43, green: 0.16, blue: 0.85)),
        (Color(red: 0.99, green: 0.94, blue: 0.87), Color(red: 0.71, green: 0.33, blue: 0.04)),
        (Color(red: 0.99, green: 0.91, blue: 0.95), Color(red: 0.75, green: 0.09, blue: 0.36)),
        (Color(red: 0.89, green: 0.97, blue: 0.91), Color(red: 0.08, green: 0.50, blue: 0.24))
    ]

    private var visibleDayCount: Int { showWeekend ? 7 : 5 }
    private var todayWeekday: Int {
        let wd = Calendar.current.component(.weekday, from: Date())
        return wd == 1 ? 7 : wd - 1
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                // Top Header Bar
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            Text("第 \(vm.currentWeek) 周")
                                .font(.system(size: 28, weight: .black, design: .rounded))
                            HStack(spacing: 4) {
                                Button {
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                        vm.setWeek(vm.currentWeek - 1)
                                    }
                                } label: {
                                    Image(systemName: "chevron.left")
                                        .font(.caption.bold())
                                        .frame(width: 26, height: 26)
                                        .background(.ultraThinMaterial, in: Circle())
                                }
                                Button {
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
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
                        Text("陕西理工大学 · 汉台 14° 晴")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                            showWeekend.toggle()
                        }
                    } label: {
                        Text(showWeekend ? "含周末" : "工作日")
                            .font(.caption.bold())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(.ultraThinMaterial, in: Capsule())
                            .overlay(Capsule().stroke(vm.skin.accentColor.opacity(0.28), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 8)

                // Next Class Card
                if let nextCourse = vm.courses.first(where: { $0.isActive(in: vm.currentWeek) }) {
                    GlassCard(cornerRadius: 20, padding: 14) {
                        HStack(spacing: 12) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(vm.skin.accentColor)
                                .frame(width: 4, height: 38)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("下节课程 · \(nextCourse.name)")
                                    .font(.subheadline.bold())
                                Text("\(nextCourse.location) · \(nextCourse.timeText)")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(vm.skin.accentColor)
                            }
                            Spacer()
                            Text("今日剩 2 节")
                                .font(.caption2.bold())
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(vm.skin.accentColor.opacity(0.14), in: Capsule())
                                .foregroundStyle(vm.skin.accentColor)
                        }
                    }
                }

                // Weekly Grid Card
                GlassCard(cornerRadius: 24, padding: 10) {
                    VStack(spacing: 6) {
                        // Weekday Header
                        HStack(spacing: 5) {
                            Text("节次")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.secondary)
                                .frame(width: 34)
                            ForEach(1...visibleDayCount, id: \.self) { day in
                                let isToday = day == todayWeekday
                                Text(allDays[day - 1])
                                    .font(.system(size: 11.5, weight: .bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                                    .background(isToday ? vm.skin.accentColor : Color.clear, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                                    .foregroundStyle(isToday ? .white : .secondary)
                            }
                        }

                        // Rows
                        ForEach(sectionRows, id: \.start) { row in
                            HStack(alignment: .top, spacing: 5) {
                                VStack(spacing: 2) {
                                    Text(row.label)
                                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                    Text(row.time)
                                        .font(.system(size: 8.5, weight: .medium))
                                        .foregroundStyle(.secondary)
                                }
                                .frame(width: 34, height: 84)

                                ForEach(1...visibleDayCount, id: \.self) { day in
                                    if let course = courseAt(day: day, section: row.start) {
                                        let style = palette[course.colorIndex % palette.count]
                                        Button { selectedCourse = course } label: {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(course.name)
                                                    .font(.system(size: showWeekend ? 9.5 : 11, weight: .bold))
                                                    .lineLimit(3)
                                                    .multilineTextAlignment(.leading)
                                                Spacer(minLength: 2)
                                                Text(course.location)
                                                    .font(.system(size: showWeekend ? 8 : 9, weight: .semibold))
                                                    .lineLimit(1)
                                                    .padding(.horizontal, 4)
                                                    .padding(.vertical, 2)
                                                    .background(.white.opacity(0.78), in: RoundedRectangle(cornerRadius: 5))
                                            }
                                            .foregroundStyle(style.fg)
                                            .padding(6)
                                            .frame(maxWidth: .infinity, minHeight: 84, alignment: .topLeading)
                                            .background(style.bg, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        }
                                        .buttonStyle(.plain)
                                    } else {
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(Color.primary.opacity(0.035))
                                            .frame(maxWidth: .infinity, minHeight: 84)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 96)
        }
        .sheet(item: $selectedCourse) { course in
            CourseDetailSheet(course: course, currentWeek: vm.currentWeek, accent: vm.skin.accentColor)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }

    private func courseAt(day: Int, section: Int) -> CourseItem? {
        vm.courses.first {
            $0.dayOfWeek == day && $0.startSection == section && $0.isActive(in: vm.currentWeek)
        }
    }
}

private struct CourseDetailSheet: View {
    let course: CourseItem
    let currentWeek: Int
    let accent: Color
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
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
                        VStack(alignment: .leading, spacing: 10) {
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
                }
                .padding()
            }
            .navigationTitle("课程详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
