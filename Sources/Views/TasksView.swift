import SwiftUI

struct TasksView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var segment = 0
    @State private var newTodoTitle = ""
    @State private var newTodoNote = ""
    @State private var hasDueDate = false
    @State private var selectedDueDate = Date().addingTimeInterval(3600 * 3)
    @State private var isMultiSelect = false
    @State private var selectedIds = Set<UUID>()
    @State private var showChaoxingLogin = false
    @State private var cxPhone = SessionStore.shared.chaoxingPhone
    @State private var cxPassword = SessionStore.shared.chaoxingPassword
    @State private var cxError: String?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("作业与待办")
                        .font(.system(size: 27, weight: .black, design: .rounded))
                    Spacer()
                    if segment == 0 {
                        Button {
                            showChaoxingLogin = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                Text("同步学习通")
                            }
                            .font(.caption.bold())
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(vm.skin.accentColor, in: Capsule())
                            .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                    } else if segment == 1 && !vm.todos.isEmpty {
                        Button {
                            withAnimation {
                                isMultiSelect.toggle()
                                selectedIds.removeAll()
                            }
                        } label: {
                            Text(isMultiSelect ? "取消多选" : "多选删除")
                                .font(.caption.bold())
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .background(.ultraThinMaterial, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 6)

                PillSegmentControl(
                    items: [
                        "学习通作业 (\(vm.homeworks.count))",
                        "个人待办 (\(vm.todos.filter { !$0.isDone }.count))"
                    ],
                    selection: $segment,
                    accent: vm.skin.accentColor
                )

                if segment == 0 {
                    VStack(spacing: 10) {
                        ForEach(vm.homeworks) { hw in
                            GlassCard(cornerRadius: 18, padding: 14) {
                                VStack(alignment: .leading, spacing: 7) {
                                    HStack {
                                        Text(hw.courseName)
                                            .font(.caption.bold())
                                            .padding(.horizontal, 9)
                                            .padding(.vertical, 3)
                                            .background(vm.skin.accentColor.opacity(0.14), in: Capsule())
                                            .foregroundStyle(vm.skin.accentColor)
                                        Spacer()
                                        Text(hw.deadlineText)
                                            .font(.caption.bold())
                                            .foregroundStyle(hw.isUrgent ? .red : .secondary)
                                    }
                                    Text(hw.title).font(.headline)
                                }
                            }
                        }
                    }
                } else {
                    // Add Todo Card with Real DatePicker & Reminder
                    GlassCard(cornerRadius: 20, padding: 14) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 8) {
                                TextField("随手记一条待办...", text: $newTodoTitle)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
                                Button {
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                        vm.addTodo(
                                            title: newTodoTitle,
                                            note: newTodoNote,
                                            dueDate: hasDueDate ? selectedDueDate : nil
                                        )
                                        newTodoTitle = ""
                                        newTodoNote = ""
                                        hasDueDate = false
                                    }
                                } label: {
                                    Text("添加")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 15)
                                        .padding(.vertical, 9)
                                        .background(vm.skin.accentColor, in: RoundedRectangle(cornerRadius: 12))
                                }
                                .buttonStyle(.plain)
                                .disabled(newTodoTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                            }

                            Toggle(isOn: $hasDueDate.animation()) {
                                Label("设置截止时间与本地提醒", systemImage: "bell.badge")
                                    .font(.caption.bold())
                            }
                            .tint(vm.skin.accentColor)

                            if hasDueDate {
                                DatePicker("截止时间", selection: $selectedDueDate, in: Date()...)
                                    .font(.caption)
                                TextField("备注（可选）", text: $newTodoNote)
                                    .font(.caption)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))
                            }
                        }
                    }

                    if isMultiSelect && !selectedIds.isEmpty {
                        Button(role: .destructive) {
                            withAnimation {
                                vm.deleteTodos(ids: selectedIds)
                                selectedIds.removeAll()
                                isMultiSelect = false
                            }
                        } label: {
                            Label("删除已选中的 \(selectedIds.count) 条待办", systemImage: "trash.fill")
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                    }

                    VStack(spacing: 10) {
                        ForEach(vm.todos) { item in
                            GlassCard(cornerRadius: 18, padding: 13) {
                                HStack(spacing: 12) {
                                    if isMultiSelect {
                                        Button {
                                            if selectedIds.contains(item.id) { selectedIds.remove(item.id) }
                                            else { selectedIds.insert(item.id) }
                                        } label: {
                                            Image(systemName: selectedIds.contains(item.id) ? "checkmark.circle.fill" : "circle")
                                                .font(.title3)
                                                .foregroundStyle(selectedIds.contains(item.id) ? .red : .secondary)
                                        }
                                        .buttonStyle(.plain)
                                    }

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.title)
                                            .font(.headline)
                                            .strikethrough(item.isDone)
                                            .foregroundStyle(item.isDone ? .secondary : .primary)
                                        if let due = item.dueDate {
                                            Text("⏰ 截止 \(due.formatted(date: .numeric, time: .shortened))")
                                                .font(.caption2.bold())
                                                .foregroundStyle(vm.skin.accentColor)
                                        }
                                        if !item.note.isEmpty {
                                            Text(item.note)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    Spacer()
                                    if !isMultiSelect {
                                        Button {
                                            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                                vm.toggleTodo(item.id)
                                            }
                                        } label: {
                                            Text(item.isDone ? "✓ 已完" : "完成")
                                                .font(.caption.bold())
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 6)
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
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 96)
        }
        .sheet(isPresented: $showChaoxingLogin) {
            NavigationStack {
                Form {
                    Section("超星学习通账号（本地 Keychain 加密保存）") {
                        TextField("手机号 / 学号", text: $cxPhone)
                        SecureField("登录密码", text: $cxPassword)
                    }
                    if let err = cxError {
                        Section { Text(err).foregroundStyle(.red).font(.caption) }
                    }
                    Section {
                        Button {
                            Task {
                                cxError = await vm.syncChaoxing(phone: cxPhone, password: cxPassword)
                                if cxError == nil { showChaoxingLogin = false }
                            }
                        } label: {
                            HStack {
                                Spacer()
                                if vm.isSyncing { ProgressView() } else { Text("登录并拉取未交作业").bold() }
                                Spacer()
                            }
                        }
                        .disabled(vm.isSyncing)
                    }
                }
                .navigationTitle("学习通同步")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { Button("取消") { showChaoxingLogin = false } }
                }
            }
            .presentationDetents([.medium])
        }
    }
}
