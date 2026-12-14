import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var vm: AppViewModel

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                Text("设置")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .padding(.top, 8)

                // Login Mode Card
                GlassCard(cornerRadius: 22, padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label("陕西理工大学账号", systemImage: "person.crop.circle.fill")
                                .font(.headline)
                            Spacer()
                            Text(vm.loginMode.badge)
                                .font(.caption2.bold())
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(vm.skin.accentColor.opacity(0.14), in: Capsule())
                                .foregroundStyle(vm.skin.accentColor)
                        }

                        VStack(spacing: 8) {
                            ForEach(LoginMode.allCases) { mode in
                                let active = vm.loginMode == mode
                                Button {
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                        vm.setLoginMode(mode)
                                    }
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(mode.title)
                                                .font(.subheadline.bold())
                                                .foregroundStyle(.primary)
                                            Text(mode.badge)
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Image(systemName: active ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(active ? vm.skin.accentColor : .secondary)
                                    }
                                    .padding(10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(active ? vm.skin.accentColor.opacity(0.10) : Color.primary.opacity(0.03))
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // Appearance Card
                GlassCard(cornerRadius: 22, padding: 16) {
                    VStack(alignment: .leading, spacing: 14) {
                        Label("外观与主题皮肤", systemImage: "paintpalette.fill")
                            .font(.headline)

                        PillSegmentControl(
                            items: ["跟随系统", "浅色", "深色"],
                            selection: Binding(
                                get: { vm.darkModePreference },
                                set: { vm.setDarkMode($0) }
                            ),
                            accent: vm.skin.accentColor
                        )

                        HStack(spacing: 0) {
                            ForEach(AppSkin.allCases) { s in
                                Button {
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                        vm.setSkin(s)
                                    }
                                } label: {
                                    VStack(spacing: 5) {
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
                                        Text(s.name)
                                            .font(.system(size: 10.5, weight: .semibold))
                                            .foregroundStyle(.primary)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                // About Card
                GlassCard(cornerRadius: 22, padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("关于陕理工助手 iOS", systemImage: "info.circle.fill")
                            .font(.headline)
                        HStack {
                            Text("当前版本").foregroundStyle(.secondary)
                            Spacer()
                            Text("v0.2.0-dev").bold()
                        }
                        .font(.subheadline)
                        Divider()
                        Link(destination: URL(string: "https://cyw.skin")!) {
                            HStack {
                                Text("官方网站 cyw.skin")
                                Spacer()
                                Image(systemName: "arrow.up.right")
                            }
                            .font(.subheadline.bold())
                        }
                        Link(destination: URL(string: "https://github.com/wcy4435/snut-helper-ios")!) {
                            HStack {
                                Text("GitHub 开源仓库")
                                Spacer()
                                Image(systemName: "arrow.up.right")
                            }
                            .font(.subheadline.bold())
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 96)
        }
    }
}
