import SwiftUI

struct ScheduleView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var selectedCourse: CourseItem?

    private let days = ["周一", "周二", "周三", "周四", "周五"]
    private let palette: [(bg: Color, fg: Color)] = [
        (Color(red: 0.92, green: 0.95, blue: 1.0), Color(red: 0.11, green: 0.31, blue: 0.85)),
        (Color(red: 0.90, green: 0.97, blue: 0.96), Color(red: 0.06, green: 0.46, blue: 0.43)),
        (Color(red: 0.95, green: 0.93, blue: 1.0), Color(red: 0.43, green: 0.16, blue: 0.85)),
        (Color(red: 0.99, green: 0.95, blue: 0.89), Color(red: 0.71, green: 0.33, blue: 0.04)),
        (Color(red: 0.99, green: 0.92, blue: 0.95), Color(red: 0.75, green: 0.09, blue: 0.36)),
        (Color(red: 0.91, green: 0.97, blue: 0.93), Color(red: 0.08, green: 0.50, blue: 0.24))
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    // Week Switcher Header
                    HStack {
                        Button { vm.setWeek(vm.currentWeek - 1) } label: {
                            Image(systemName: "chevron.left.circle.fill").font(.title3)
                        }
                        Spacer()
                        VStack(spacing: 2) {
                            Text("第 \(vm.currentWeek) 周")
                                .font(.title2.bold())
                            Text("陕西理工大学 · 汉台")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button { vm.setWeek(vm.currentWeek + 1) } label: {
                            Image(systemName: "chevron.right.circle.fill").font(.title3)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    // Timetable Grid (Mon-Fri, 5 blocks x 2 sections)
                    VStack(spacing: 8) {
                        HStack(spacing: 6) {
                            ForEach(0..<5, id: \.self) { idx in
                                Text(days[idx])
                                    .font(.caption.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 6)
                                    .background(idx == 2 ? vm.skin.accentColor : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                                    .foregroundStyle(idx == 2 ? .white : .secondary)
                            }
                        }

                        ForEach([1, 3, 5, 7, 9], id: \.self) { startSec in
                            HStack(alignment: .top, spacing: 6) {
                                ForEach(1...5, id: \.self) { day in
                                    if let course = courseAt(day: day, section: startSec) {
                                        let style = palette[course.colorIndex % palette.count]
                                        Button { selectedCourse = course } label: {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(course.name)
                                                    .font(.caption.bold())
                                                    .lineLimit(3)
                                                    .multilineTextAlignment(.leading)
                                                Spacer(minLength: 2)
                                                Text(course.location)
                                                    .font(.system(size: 10, weight: .semibold))
                                                    .padding(.horizontal, 5)
                                                    .padding(.vertical, 2)
                                                    .background(.white.opacity(0.75), in: RoundedRectangle(cornerRadius: 5))
                                            }
                                            .foregroundStyle(style.fg)
                                            .padding(7)
                                            .frame(maxWidth: .infinity, minHeight: 86, alignment: .topLeading)
                                            .background(style.bg, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        }
                                        .buttonStyle(.plain)
                                    } else {
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(Color.secondary.opacity(0.06))
                                            .frame(maxWidth: .infinity, minHeight: 86)
                                    }
                                }
                            }
                        }
                    }
                    .padding(12)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
                .padding()
            }
            .navigationTitle("课表")
            .sheet(item: $selectedCourse) { course in
                CourseDetailSheet(course: course, currentWeek: vm.currentWeek)
                    .presentationDetents([.medium])
            }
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

    var body: some View {
        NavigationStack {
            List {
                Section("课程信息") {
                    LabeledContent("课程名称", value: course.name)
                    LabeledContent("上课地点", value: course.location)
                    LabeledContent("任课教师", value: course.teacher)
                    LabeledContent("上课时间", value: course.timeText)
                }
                Section("结课进度") {
                    let done = course.completedWeeksCount(currentWeek: currentWeek)
                    let total = max(course.weeks.count, 1)
                    let left = course.remainingWeeksCount(currentWeek: currentWeek)
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("已上 \(done) / 共 \(total) 周")
                                .font(.subheadline.bold())
                            Spacer()
                            Text(left == 0 ? "已结课" : "还剩 \(left) 周结课")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                        }
                        ProgressView(value: Double(done), total: Double(total))
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("课程详情")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
