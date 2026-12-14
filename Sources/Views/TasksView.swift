import SwiftUI

struct TasksView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var segment = 0
    @State private var newTodoTitle = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Picker("", selection: $segment) {
                    Text("学习通作业 (\(vm.homeworks.count))").tag(0)
                    Text("个人待办 (\(vm.todos.filter { !$0.isDone }.count))").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                if segment == 0 {
                    List(vm.homeworks) { hw in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(hw.courseName)
                                    .font(.caption.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(vm.skin.accentColor.opacity(0.14), in: Capsule())
                                    .foregroundStyle(vm.skin.accentColor)
                                Spacer()
                                Text(hw.deadlineText)
                                    .font(.caption.bold())
                                    .foregroundStyle(hw.isUrgent ? .red : .secondary)
                            }
                            Text(hw.title)
                                .font(.headline)
                        }
                        .padding(.vertical, 4)
                    }
                } else {
                    VStack(spacing: 10) {
                        HStack(spacing: 10) {
                            TextField("随手记一条待办...", text: $newTodoTitle)
                                .textFieldStyle(.roundedBorder)
                            Button("添加") {
                                vm.addTodo(title: newTodoTitle)
                                newTodoTitle = ""
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(newTodoTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                        .padding(.horizontal)

                        List {
                            ForEach(vm.todos) { item in
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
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
                                    Button(item.isDone ? "已完" : "完成") {
                                        vm.toggleTodo(item.id)
                                    }
                                    .buttonStyle(.bordered)
                                    .tint(item.isDone ? .green : vm.skin.accentColor)
                                }
                            }
                            .onDelete(perform: vm.deleteTodos)
                        }
                    }
                }
            }
            .navigationTitle("作业与待办")
        }
    }
}
