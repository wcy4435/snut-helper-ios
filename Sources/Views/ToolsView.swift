import SwiftUI
import WebKit

struct CampusWebDestination: Identifiable {
    let id = UUID()
    let title: String
    let url: URL
}

struct ToolsView: View {
    @EnvironmentObject var vm: AppViewModel
    @State private var activeWeb: CampusWebDestination?

    private let webTools: [(title: String, subtitle: String, icon: String, color: Color, url: URL)] = [
        ("一网通办", "统一认证免登直达", "building.columns.fill", .blue, SnutCasAuthService.ehallURL),
        ("学校图书馆", "馆藏与文献检索", "books.vertical.fill", .green, SnutCasAuthService.libraryURL),
        ("修改密码", "统一认证密码管理", "key.fill", .orange, SnutCasAuthService.passwordResetURL),
        ("统一认证登录", "获取 7 天免登会话", "person.badge.shield.checkmark.fill", .purple, SnutCasAuthService.casLoginURL)
    ]

    var body: some View {
        NavigationStack {
            List {
                Section("全校免登网页工具（自动共享 Cookie）") {
                    ForEach(webTools, id: \.title) { tool in
                        Button {
                            activeWeb = CampusWebDestination(title: tool.title, url: tool.url)
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: tool.icon)
                                    .font(.title3)
                                    .foregroundStyle(.white)
                                    .frame(width: 40, height: 40)
                                    .background(tool.color, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(tool.title).font(.headline).foregroundStyle(.primary)
                                    Text(tool.subtitle).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 3)
                        }
                    }
                }

                Section("开发路线（iOS 原生适配中）") {
                    Label("查空教室 / 查宿舍电费 / 校园网管理", systemImage: "sparkles")
                    Label("WidgetKit 深浅色桌面小组件", systemImage: "square.grid.2x2")
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            .navigationTitle("校园工具箱")
            .sheet(item: $activeWeb, onDismiss: {
                Task {
                    _ = await SnutCasAuthService.shared.captureCookiesFromWebView()
                    vm.refreshCasSessionState()
                }
            }) { dest in
                InAppBrowserSheet(destination: dest)
            }
        }
    }
}

private struct InAppBrowserSheet: View {
    let destination: CampusWebDestination
    @Environment(\.dismiss) private var dismiss
    @State private var useDesktopUA = false

    var body: some View {
        NavigationStack {
            CampusWebView(url: destination.url, useDesktopUA: useDesktopUA)
                .navigationTitle(destination.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("关闭") { dismiss() }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(useDesktopUA ? "电脑 UA" : "手机 UA") {
                            useDesktopUA.toggle()
                        }
                        .font(.caption.bold())
                    }
                }
        }
        .task {
            await SnutCasAuthService.shared.syncCookiesToWebView()
        }
    }
}

private struct CampusWebView: UIViewRepresentable {
    let url: URL
    let useDesktopUA: Bool

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.allowsBackForwardNavigationGestures = true
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let targetUA = useDesktopUA
            ? "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"
            : nil
        if webView.customUserAgent != targetUA {
            webView.customUserAgent = targetUA
            webView.reload()
        }
    }
}
