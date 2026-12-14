import SwiftUI

struct ContentView: View {
    @EnvironmentObject var vm: AppViewModel

    var body: some View {
        TabView {
            ScheduleView()
                .tabItem { Label("课表", systemImage: "calendar") }

            TasksView()
                .tabItem { Label("作业与待办", systemImage: "checklist") }

            ExamsView()
                .tabItem { Label("考试", systemImage: "graduationcap") }

            ToolsView()
                .tabItem { Label("工具", systemImage: "wrench.and.screwdriver") }

            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape") }
        }
    }
}
