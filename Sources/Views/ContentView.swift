import SwiftUI

struct ContentView: View {
    @EnvironmentObject var vm: AppViewModel
    @Environment(\.colorScheme) var scheme
    @State private var selectedTab: Int = 0
    @Namespace private var dockNS

    private let tabs: [(title: String, icon: String)] = [
        ("课表", "calendar"),
        ("待办", "checklist"),
        ("考试", "graduationcap.fill"),
        ("工具", "wrench.and.screwdriver.fill"),
        ("设置", "gearshape.fill")
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            SnutAmbientBackground()

            TabView(selection: $selectedTab) {
                ScheduleView().tag(0)
                TasksView().tag(1)
                ExamsView().tag(2)
                ToolsView().tag(3)
                SettingsView().tag(4)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea(edges: .bottom)

            // Floating Liquid-Glass Pill Dock
            HStack(spacing: 4) {
                ForEach(tabs.indices, id: \.self) { idx in
                    let isSelected = selectedTab == idx
                    Button {
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                            selectedTab = idx
                        }
                    } label: {
                        VStack(spacing: 3) {
                            Image(systemName: tabs[idx].icon)
                                .font(.system(size: 17, weight: isSelected ? .bold : .medium))
                            Text(tabs[idx].title)
                                .font(.system(size: 10, weight: isSelected ? .bold : .semibold))
                        }
                        .foregroundStyle(isSelected ? .white : .secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(vm.skin.accentColor)
                                    .matchedGeometryEffect(id: "dock_active", in: dockNS)
                                    .shadow(color: vm.skin.accentColor.opacity(0.38), radius: 10, x: 0, y: 4)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(6)
            .background(
                Capsule()
                    .fill(.ultraThinMaterial)
                    .overlay(
                        Capsule()
                            .fill(scheme == .dark ? Color.black.opacity(0.28) : Color.white.opacity(0.55))
                    )
                    .overlay(
                        Capsule()
                            .stroke(
                                scheme == .dark ? Color.white.opacity(0.16) : Color.white.opacity(0.92),
                                lineWidth: 1.2
                            )
                    )
                    .shadow(color: Color.black.opacity(scheme == .dark ? 0.45 : 0.14), radius: 22, x: 0, y: 10)
            )
            .padding(.horizontal, 18)
            .padding(.bottom, 10)
        }
    }
}
