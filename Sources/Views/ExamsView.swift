import SwiftUI

struct ExamsView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var segment = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Picker("", selection: $segment) {
                    Text("考试安排 (\(vm.exams.count))").tag(0)
                    Text("历年成绩 (\(vm.grades.count))").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                if segment == 0 {
                    List(vm.exams) { exam in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(exam.courseName).font(.headline)
                            Text("⏰ \(exam.timeText)").font(.subheadline).foregroundStyle(.secondary)
                            HStack {
                                Label(exam.location, systemImage: "mappin.and.ellipse")
                                Spacer()
                                Text("座位号：\(exam.seatNumber)")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color.orange.opacity(0.16), in: Capsule())
                                    .foregroundStyle(.orange)
                            }
                            .font(.caption)
                        }
                        .padding(.vertical, 4)
                    }
                } else {
                    List {
                        Section {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text("加权平均绩点（GPA）").font(.caption).foregroundStyle(.secondary)
                                    Text(String(format: "%.2f", vm.weightedGPA))
                                        .font(.largeTitle.bold())
                                        .foregroundStyle(vm.skin.accentColor)
                                }
                                Spacer()
                                Text("共 \(vm.grades.count) 门课程")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Section("成绩明细") {
                            ForEach(vm.grades) { g in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(g.courseName).font(.headline)
                                        Text("\(g.semester) · 学分 \(String(format: "%.1f", g.credit))")
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing) {
                                        Text("\(g.score) 分").font(.headline).foregroundStyle(.green)
                                        Text("绩点 \(String(format: "%.1f", g.gpa))").font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("考试与成绩")
        }
    }
}
