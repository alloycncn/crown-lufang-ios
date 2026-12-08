# CrownLufang iOS 工程（皇冠路放 · 手机端）

对标参考《My Carplay》/ 上游 CarWithin 的 iPhone 端骨架。本机 Windows 不具备 iOS 编译链，
本工程只维护源码与工程定义；**编译在云端 GitHub Actions 的 Mac runner 上完成**，本机不装虚拟机。

## 1. 现状边界

- 已具备：标准 Xcode 工程结构、App 入口、主页（状态卡 + 启动按钮 + 连接卡片 + 设置入口）、
  设置页骨架、输出/接收配置模型与本地持久化、布局模型与下发通道封装。
- 未接入（TODO 接入点已在代码标注）：真实 WebSocket 会话、视频/音频二进制帧收发、
  私有 CarPlay 会话、各连接通道（浏览器 / CarLife / AirPlay / CarLink 中继 / iPad 接收屏）。
- 本期产物定位：**可编译、可侧载、界面与配置骨架**；会话链路对照上游 `xmz28/CarWithin` 后续补全。

## 2. 目录结构

```
ios-app/
├── project.yml                      # XcodeGen 工程定义（云端 xcodegen generate 生成 .xcodeproj）
├── exportOptions.plist              # 后续 development 签名导出参考
├── App/
│   ├── main.swift                   # UIKit 入口
│   ├── AppDelegate.swift
│   ├── SceneDelegate.swift
│   ├── HomeViewController.swift     # 主页
│   ├── SettingsPageController.swift # 设置页骨架（迁移自 code/ios）
│   ├── AppBrand.swift
│   ├── SettingsModel.swift
│   ├── ReceiverConfiguration.swift
│   ├── CarPlayLayout.swift
│   ├── LayoutPusher.swift
│   ├── ConfigStore.swift            # UserDefaults 持久化
│   ├── Info.plist
│   ├── CrownLufang.entitlements
│   └── Assets.xcassets/             # 占位图标（待补位图）
└── .github/workflows/build-ios.yml  # 云端出 unsigned IPA
```

## 3. 云端出包（GitHub Actions）

前置：把本目录推到 GitHub 仓库（公开仓库标准 runner 免费；私有仓库受 Free 额度限制）。

1. 推送 `main`/`master` 分支，或在 Actions 页手动 `Run workflow`。
2. 流水线步骤：
   - 选 Xcode（优先 Xcode 27.0，回落系统默认）；
   - `brew install xcodegen` → `xcodegen generate`；
   - `xcodebuild archive`，`CODE_SIGNING_ALLOWED=NO` 免签归档；
   - 手工按 `Payload/*.app` 结构打成 **unsigned IPA**；
   - 上传为 artifact `CrownLufang-unsigned-ipa`。
3. 在 Actions 运行结果页下载 IPA。

> 本机 github.com 主站此前实测 443 被挡，推代码与 Actions 页面可能需要代理；api.github.com / codeload 域可达。

## 4. 签名与侧载到 iPhone

1. 下载云端 unsigned IPA 到本机。
2. 爱思助手 → 工具箱 → IPA 文件签名，登录本人 Apple ID 完成个人签（免费账号 7 天有效）。
3. 爱思安装到设备；手机端 **设置 → 通用 → VPN 与设备管理** 信任对应证书。
4. 后续若在 CI 内签名，需把开发者证书 / 描述文件作为 secrets 注入，再用 `exportOptions.plist` 走 development 导出。

## 5. 关键参数

| 项 | 值 |
| --- | --- |
| Bundle ID | `com.toyota.crown.lufang` |
| 最低系统 | iOS 16.0 |
| 架构 | arm64 |
| 设备族 | iPhone + iPad |
| 版本 | 1.0.0 (1) |
| 后台模式 | audio、bluetooth-central |

## 6. 对照资料

- 布局/消息集：`../REFERENCE_LAYOUT.md`
- 协议契约：`../PROTOCOL.md`
- 安卓端：`../android-phone/`（APK 不能装 iPhone）
- 上游开源：GitHub `xmz28/CarWithin`（AGPL-3.0）
