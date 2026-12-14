<div align="center">

# 🎓 陕理工助手 · SNUT Helper (iOS)

**陕西理工大学校园助手 iOS 原生版（SwiftUI）· 云端自动构建 `.ipa`**

[![Platform](https://img.shields.io/badge/iOS-16.0%2B-000000?logo=apple&logoColor=white)](https://github.com/wcy4435/snut-helper-ios/actions)
[![SwiftUI](https://img.shields.io/badge/Swift-SwiftUI-F05138?logo=swift&logoColor=white)](https://developer.apple.com/xcode/swiftui/)
[![Built with Antigravity & Gemini](https://img.shields.io/badge/Built%20with-Antigravity%20%26%20Gemini-4285F4?logo=googlegemini&logoColor=white)](https://cyw.skin)
[![License](https://img.shields.io/badge/License-GPL--3.0-111827)](LICENSE)

[🌐 官方网站 cyw.skin](https://cyw.skin) ·
[🤖 Android 正式版仓库](https://github.com/wcy4435/snut-helper) ·
[📦 下载最新构建 IPA](https://github.com/wcy4435/snut-helper-ios/actions)

</div>

---

## ✨ 项目简介

本项目为 **陕理工助手（SnutHelper）** 的 iOS 原生客户端仓库（SwiftUI + WebKit + Keychain），与 Android 正式版共享已验证的陕西理工大学统一认证（CAS）、树维教务、学习通与校园工具箱协议，**零第三方商业 SDK、零广告、纯原生轻量构建**。

### 当前已搭建模块（v0.1 骨架）
- **📅 课表（ScheduleView）**：周次切换、周一至周五课表网格、点击课程查看结课进度条。
- **✅ 作业与待办（TasksView）**：学习通待交作业与独立个人待办双标签页，支持新增、完成与左滑删除。
- **🎓 考试与成绩（ExamsView）**：考场座位号列表、历年成绩与加权 GPA 自动汇总。
- **🌐 校园工具箱（ToolsView）**：内置 `WKWebView` 浏览器支持一网通办、图书馆、改密码与统一认证登录，支持**手机/电脑 UA 切换**与 **Cookie 双向同步**。
- **⚙️ 设置（SettingsView）**：三模式登录切换、深浅双模式与 6 套原生主题皮肤。
- **☁️ 免 Mac 云端自动打包**：内置 `.github/workflows/build-ipa.yml`，每次推送代码自动在 `macos-latest` 云端使用 XcodeGen + Xcode 打包未签名 ARM64 `.ipa` 安装包。

## 📥 获取最新 `.ipa` 安装包
1. 打开本仓库顶部的 **Actions** 页面 → 点开最新的 **Build iOS IPA** 运行记录。
2. 在底部 **Artifacts** 区域下载 `SnutHelper-iOS-unsigned-ipa` 解压即可得到 `SnutHelper-iOS-unsigned.ipa`。
3. 可用于 iOS 模拟器、巨魔（TrollStore）、AltStore / SideStore 或自签工具安装。

## 👨‍💻 作者与贡献者
- **作者**：`wcy4435`
- **AI 协作开发**：**Antigravity & Gemini**（Google DeepMind）
