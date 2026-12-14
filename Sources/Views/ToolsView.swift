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
    @State private var foodResult: String = "点击随机抽取今天吃什么"
    private let campusFoods = ["南区一楼麻辣烫", "北区二楼黄焖鸡", "铁板炒饭", "汉中热米皮 + 菜豆腐", "牛肉拉面", "冒菜", "猪脚饭", "螺蛳粉", "轻食鸡胸肉沙拉", "锅盔配豆浆"]

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
    private let webTools: [(title: String, subtitle: String, icon: String, color: Color, url: URL)] = [
        ("一网通办", "7天免登直达", "building.columns.fill", .blue, SnutCasAuthService.ehallURL),
        ("学校图书馆", "文献与座位", "books.vertical.fill", .green, SnutCasAuthService.libraryURL),
        ("修改密码", "统一认证安全", "key.fill", .orange, SnutCasAuthService.passwordResetURL),
        ("统一认证登录", "获取免登票据", "person.badge.shield.checkmark.fill", .purple, SnutCasAuthService.casLoginURL)
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("校园工具箱")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                    Spacer()
                    Text(vm.hasCasSession ? "免登已就绪" : "点击登录免登")
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background((vm.hasCasSession ? Color.green : vm.skin.accentColor).opacity(0.14), in: Capsule())
                        .foregroundStyle(vm.hasCasSession ? .green : vm.skin.accentColor)
                }
                .padding(.top, 8)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(webTools, id: \.title) { tool in
                        Button {
                            activeWeb = CampusWebDestination(title: tool.title, url: tool.url)
                        } label: {
                            GlassCard(cornerRadius: 22, padding: 16) {
                                VStack(alignment: .leading, spacing: 12) {
                                    Image(systemName: tool.icon)
                                        .font(.title2)
                                        .foregroundStyle(.white)
                                        .frame(width: 44, height: 44)
                                        .background(tool.color.gradient, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(tool.title)
                                            .font(.headline)
                                            .foregroundStyle(.primary)
                                        Text(tool.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }

                GlassCard(cornerRadius: 22, padding: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Label("今天吃什么", systemImage: "fork.knife")
                                .font(.headline)
                            Text(foodResult)
                                .font(.subheadline.bold())
                                .foregroundStyle(vm.skin.accentColor)
                        }
                        Spacer()
                        Button("抽一个") {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                                foodResult = campusFoods.randomElement() ?? "汉中热米皮"
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(vm.skin.accentColor)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 96)
        }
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

private struct InAppBrowserSheet: View {
    let destination: CampusWebDestination
    @Environment(\.dismiss) private var dismiss
    @State private var useDesktopUA = false
    @State private var progress: Double = 0.0
    @State private var webRef = WebViewControllerBox()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if progress > 0 && progress < 1.0 {
                    ProgressView(value: progress)
                        .progressViewStyle(.linear)
                }
                CampusWebView(
                    url: destination.url,
                    useDesktopUA: useDesktopUA,
                    progress: $progress,
                    box: webRef
                )
            }
            .navigationTitle(destination.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 12) {
                        Button("关闭") { dismiss() }
                        Button { webRef.webView?.goBack() } label: {
                            Image(systemName: "chevron.backward")
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 10) {
                        Button(useDesktopUA ? "电脑版" : "手机版") {
                            useDesktopUA.toggle()
                        }
                        .font(.caption.bold())
                        Button { webRef.webView?.reload() } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                }
            }
        }
        .task {
            await SnutCasAuthService.shared.syncCookiesToWebView()
        }
    }
}

private final class WebViewControllerBox {
    weak var webView: WKWebView?
}

private struct CampusWebView: UIViewRepresentable {
    let url: URL
    let useDesktopUA: Bool
    @Binding var progress: Double
    let box: WebViewControllerBox

    func makeCoordinator() -> Coordinator { Coordinator(progress: $progress) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.allowsBackForwardNavigationGestures = true
        context.coordinator.observe(webView)
        box.webView = webView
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

    final class Coordinator: NSObject {
        @Binding var progress: Double
        private var obs: NSKeyValueObservation?

        init(progress: Binding<Double>) {
            _progress = progress
        }

        func observe(_ webView: WKWebView) {
            obs = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] wv, _ in
                DispatchQueue.main.async {
                    self?.progress = wv.estimatedProgress
                }
            }
        }
    }
}
