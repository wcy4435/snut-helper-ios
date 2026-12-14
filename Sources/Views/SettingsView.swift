import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var vm: AppViewModel

    var body: some View {
        NavigationStack {
            Form {
                Section("陕西理工大学账号") {
                    HStack {
                        Text("当前登录模式")
                        Spacer()
                        Text("\(vm.loginMode.title) · \(vm.loginMode.badge)")
                            .font(.caption.bold())
                            .foregroundStyle(vm.skin.accentColor)
                    }
                    Picker("切换模式", selection: Binding(
                        get: { vm.loginMode },
                        set: { vm.setLoginMode($0) }
                    )) {
                        ForEach(LoginMode.allCases) { mode in
                            Text("\(mode.title)（\(mode.badge)）").tag(mode)
                        }
                    }
                    HStack {
                        Text("统一认证会话状态")
                        Spacer()
                        Text(vm.hasCasSession ? "已缓存 CASTGC" : "未登录（可前往工具页登录）")
                            .font(.caption)
                            .foregroundStyle(vm.hasCasSession ? .green : .secondary)
                    }
                }

                Section("外观与主题皮肤") {
                    Picker("深浅模式", selection: Binding(
                        get: { vm.darkModePreference },
                        set: { vm.setDarkMode($0) }
                    )) {
                        Text("跟随系统").tag(0)
                        Text("浅色").tag(1)
                        Text("深色").tag(2)
                    }
                    .pickerStyle(.segmented)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(AppSkin.allCases) { s in
                                Button {
                                    vm.setSkin(s)
                                } label: {
                                    VStack(spacing: 4) {
                                        Circle()
                                            .fill(s.accentColor)
                                            .frame(width: 30, height: 30)
                                            .overlay {
                                                if vm.skin == s {
                                                    Image(systemName: "checkmark")
                                                        .font(.caption.bold())
                                                        .foregroundStyle(.white)
                                                }
                                            }
                                        Text(s.name).font(.caption2).foregroundStyle(.primary)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("关于陕理工助手 iOS") {
                    LabeledContent("版本", value: "v0.1.0 (Early Preview)")
                    Link("官方网站 cyw.skin", destination: URL(string: "https://cyw.skin")!)
                    Link("GitHub 开源仓库", destination: URL(string: "https://github.com/wcy4435/snut-helper-ios")!)
                }
            }
            .navigationTitle("设置")
        }
    }
}
