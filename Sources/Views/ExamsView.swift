import SwiftUI

struct ExamsView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var segment = 0
    @State private var showGpaSim = false
    @State private var simTargetScore: Double = 88
    @State private var simCredit: Double = 3.0

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("考试与成绩")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                    Spacer()
                    Button { showGpaSim = true } label: {
                        Text("GPA 模拟")
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(.ultraThinMaterial, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    Button {
                        Task { await vm.syncExamsAndGrades() }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                            Text("同步")
                        }
                        .font(.caption.bold())
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(vm.skin.accentColor, in: Capsule())
                        .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 8)

                PillSegmentControl(
                    items: ["考试安排 (\(vm.exams.count))", "历年成绩 (\(vm.grades.count))"],
                    selection: $segment,
                    accent: vm.skin.accentColor
                )

                if segment == 0 {
                    VStack(spacing: 12) {
                        ForEach(vm.exams) { exam in
                            GlassCard(cornerRadius: 20, padding: 16) {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text(exam.courseName).font(.headline)
                                        Spacer()
                                        Text("座位 \(exam.seatNumber)")
                                            .font(.caption.bold())
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 4)
                                            .background(Color.orange.opacity(0.16), in: Capsule())
                                            .foregroundStyle(.orange)
                                    }
                                    Label(exam.timeText, systemImage: "clock.fill")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                    Label(exam.location, systemImage: "mappin.and.ellipse")
                                        .font(.subheadline)
                                        .foregroundStyle(vm.skin.accentColor)
                                }
                            }
                        }
                    }
                } else {
                    GlassCard(cornerRadius: 22, padding: 18) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("加权平均绩点（GPA）")
                                    .font(.caption.bold())
                                    .foregroundStyle(.secondary)
                                Text(String(format: "%.2f", vm.weightedGPA))
                                    .font(.system(size: 40, weight: .black, design: .rounded))
                                    .foregroundStyle(vm.skin.accentColor)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 4) {
                                Text("已修 \(vm.grades.count) 门")
                                    .font(.subheadline.bold())
                                Text("后台巡检出分提醒")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    VStack(spacing: 10) {
                        ForEach(vm.grades) { g in
                            GlassCard(cornerRadius: 18, padding: 14) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(g.courseName).font(.headline)
                                        Text("\(g.semester) · 学分 \(String(format: "%.1f", g.credit))")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text("\(g.score) 分")
                                            .font(.headline.bold())
                                            .foregroundStyle(.green)
                                        Text("绩点 \(String(format: "%.1f", g.gpa))")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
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
        .sheet(isPresented: $showGpaSim) {
            NavigationStack {
                Form {
                    Section("当前实修绩点") {
                        LabeledContent("加权平均 GPA", value: String(format: "%.2f", vm.weightedGPA))
                    }
                    Section("新增一门课程预测") {
                        Stepper("预计分数：\(Int(simTargetScore)) 分", value: $simTargetScore, in: 60...100, step: 1)
                        Stepper("课程学分：\(String(format: "%.1f", simCredit)) 学分", value: $simCredit, in: 0.5...6.0, step: 0.5)
                        let predGpa = max(0, (simTargetScore - 50) / 10.0)
                        let curCredits = vm.grades.reduce(0.0) { $0 + $1.credit }
                        let newAvg = (vm.weightedGPA * curCredits + predGpa * simCredit) / max(0.1, curCredits + simCredit)
                        LabeledContent("预测总 GPA", value: String(format: "%.2f", newAvg))
                    }
                }
                .navigationTitle("GPA 模拟器")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) { Button("完成") { showGpaSim = false } }
                }
            }
            .presentationDetents([.medium])
        }
    }
}
