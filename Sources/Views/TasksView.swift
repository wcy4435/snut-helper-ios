import SwiftUI

struct TasksView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var segment = 0
    @State private var newTodoTitle = ""
    @State private var quickDueTag: String = "今晚22点"

    private let quickDueOptions = ["今天18点", "今晚22点", "明天9点", "无截止"]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                Text("作业与待办")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .padding(.top, 8)

                PillSegmentControl(
                    items: [
                        "学习通作业 (\(vm.homeworks.count))",
                        "个人待办 (\(vm.todos.filter { !$0.isDone }.count))"
                    ],
                    selection: $segment,
                    accent: vm.skin.accentColor
                )

                if segment == 0 {
                    VStack(spacing: 12) {
                        ForEach(vm.homeworks) { hw in
                            GlassCard(cornerRadius: 20, padding: 16) {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text(hw.courseName)
                                            .font(.caption.bold())
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 4)
                                            .background(vm.skin.accentColor.opacity(0.14), in: Capsule())
                                            .foregroundStyle(vm.skin.accentColor)
                                        Spacer()
                                        Text(hw.deadlineText)
                                            .font(.caption.bold())
                                            .padding(.horizontal, 9)
                                            .padding(.vertical, 4)
                                            .background((hw.isUrgent ? Color.red : Color.secondary).opacity(0.14), in: Capsule())
                                            .foregroundStyle(hw.isUrgent ? .red : .secondary)
                                    }
                                    Text(hw.title)
                                        .font(.headline)
                                }
                            }
                        }
                    }
                } else {
                    // Quick Add Card
                    GlassCard(cornerRadius: 22, padding: 14) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 10) {
                                TextField("随手记一条待办...", text: $newTodoTitle)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 10)
                                    .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
                                Button {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                        let note = quickDueTag == "无截止" ? "" : "截止：\(quickDueTag)"
                                        vm.addTodo(title: newTodoTitle, note: note)
                                        newTodoTitle = ""
                                    }
                                } label: {
                                    Text("添加")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 10)
                                        .background(vm.skin.accentColor, in: RoundedRectangle(cornerRadius: 12))
                                }
                                .buttonStyle(.plain)
                                .disabled(newTodoTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                            }

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(quickDueOptions, id: \.self) { opt in
                                        let active = quickDueTag == opt
                                        Button {
                                            quickDueTag = opt
                                        } label: {
                                            Text(opt)
                                                .font(.caption.bold())
                                                .padding(.horizontal, 11)
                                                .padding(.vertical, 5)
                                                .background(active ? vm.skin.accentColor.opacity(0.18) : Color.primary.opacity(0.05), in: Capsule())
                                                .foregroundStyle(active ? vm.skin.accentColor : .secondary)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }

                    // Todo Cards
                    VStack(spacing: 10) {
                        ForEach(vm.todos) { item in
                            GlassCard(cornerRadius: 18, padding: 14) {
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(item.title)
                                            .font(.headline)
                                            .strikethrough(item.isDone)
                                            .foregroundStyle(item.isDone ? .secondary : .primary)
                                        if !item.note.isEmpty {
                                            Text(item.note)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    Button {
                                        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                                            vm.toggleTodo(item.id)
                                        }
                                    } label: {
                                        HStack(spacing: 4) {
                                            Image(systemName: item.isDone ? "checkmark.circle.fill" : "checkmark")
                                            Text(item.isDone ? "已完" : "完成")
                                        }
                                        .font(.caption.bold())
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background((item.isDone ? Color.green : vm.skin.accentColor).opacity(0.15), in: Capsule())
                                        .foregroundStyle(item.isDone ? .green : vm.skin.accentColor)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 96)
        }
    }
}
