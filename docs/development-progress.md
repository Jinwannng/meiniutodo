# MeiniuTodo 开发进程与归档记录

- **归档日期**：2026-12-05
- **当前状态**：阶段性开发结束，项目暂时归档（可随时恢复）
- **当前版本**：`0.5.0 (Build 5)` + 收尾优化（已安装至 `/Applications/MeiniuTodo.app` 并配置开机自启）
- **代码仓库**：https://github.com/Jinwannng/meiniutodo（主线 `main`）

---

## 1. 产品定位与核心契约

MeiniuTodo 是一款轻量的原生 macOS 14+ 菜单栏专注计时应用，灵感来自 Aware 与 TomatoBar。

- **静默自动**：持续使用设备达到 `Activation Window`（默认 1 分钟）后自动开始 `Session`（默认 40 分钟）；短暂离开在 `Away Grace Period`（默认 1 分钟）内返回可继续本次专注，超时则静默记为 `away` 结束。
- **低干扰反馈**：HUD 与系统通知中心二选一；陈述式文案，不打断当前焦点；支持原生 `BorderBeamKit` 动效 HUD 与统一声景。
- **本地隐私**：仅检查本地输入经过时间，绝不记录键盘/鼠标内容，无账号、无云同步、无埋点与网络请求。

---

## 2. 迭代历程

| 阶段 | 主要交付内容 | 关键演进 |
| --- | --- | --- |
| **MVP / Session Engine** | 原生菜单栏壳子、Activity 检测器、Session 状态机、恢复与持久化 | 建立 `MeiniuTodoCore` 与 `MeiniuTodo` 分层架构，确立领域术语（`CONTEXT.md`）与本地 elapsed-time 检测方案（ADR 0001）。 |
| **0.2.1 Boundary Correctness** | 边界正确性修复、可键入时长编辑器、声音授权刷新、完成/离开 HUD | 明确 `completed` 与 `away` 同时到达的优先级，引入 `DurationInputParser` 与回退校验。 |
| **0.3 Meiniu Signal** | 统一事件反馈策略、HUD / 通知中心分发、内置合成提示音、最近结果标记 | 引入 `SessionFeedbackPolicy` 与纯内存 WAV 合成的 `MeiniuSignatureSoundPlayer`，不依赖外部音频文件。 |
| **0.4 Explainable Autopilot** | 状态解释、连续活动计时、Away Return Receipt、运行中 Extend（+5/+10 分钟） | 解释自动开始与离开宽限状态，支持运行中延长截止时间（上限 180 分钟）。 |
| **0.5 Calm Controls** | 快捷时长预设（20/40/60m）、URL Scheme（`meiniutodo://`）、今日摘要、HUD 位置与时长设置 | 完善双语（English / 简体中文）支持、无障碍标注与 `0.5.0` 验收清单。 |
| **HUD 实验与原生化（PR #3）** | 尝试 WebView `ThinkingOrbs` 后切换为原生 SwiftUI `BorderBeamKit` | 放弃 WebView 方案，改为轻量原生边框流光 HUD，按状态映射色彩与方向。 |
| **品牌与图标整理（PR #4 / #5）** | 简化公开 README，分离应用图标、README Logo 与菜单栏模板图标 | 确立 `Resources/Icons/` 资产分离；应用图标后续仍可按需以 Apple Icon Composer `.icon` 稿进一步精修。 |
| **最终收尾优化（归档前）** | 原生 `NSPopover` 自适应排版、精简「活动」页、补齐全生命周期声景、清理死代码 | 消除弹窗多余留白与嵌套描边，补齐开始/停止/完成音效并修复 HUD+系统默认声音的静音缺陷，移除废弃的 `ThinkingOrbs` 实验文件与 JS 资源包。 |

---

## 3. 归档前最终收尾细节

1. **菜单栏弹窗与信息架构**
   - 改用原生 `NSPopover` + `NSHostingController.sizingOptions = [.preferredContentSize]`，由系统接管材质、箭头与单层外阴影。
   - 「计时」与「活动」两页均按内容自然收底，无固定 `300pt` 留白；仅「设置」页保留滚动视图并按「计时与菜单栏 / 提醒与声音 / 通用」三段分组。
   - 「活动」页移除「距上次有效输入」调试项，将状态与连续时长合并为单行标题，隐私说明收进 `?` 悬停提示，今日摘要省略零值计数；「实验性被动媒体辅助」移至「设置 → 通用」。
   - 「计时」页快捷时长按钮增加当前命中高亮态。

2. **音效系统升级**
   - 新增 `SessionSoundCue`（`startedManual`、`startedAutomatic`、`cancelled`、`completedStrong`、`completedMedium`），新安装默认启用 `meiniuSignature`。
   - `MeiniuSignatureSoundPlayer` 升级为平滑包络与泛音合成（启动上行五度、停止下行五度、完成上行和弦、离开静默），同时支持 `systemDefault` 下使用原生 `Tink` / `Pop` / `Glass` 提示音，彻底修复 `HUD + 系统默认` 原本完全无声的问题；退出 App 与重启恢复历史记录保持静默。

3. **工程清理**
   - 删除无引用的 `ThinkingOrbsWebView.swift`、`Sources/MeiniuTodo/Resources/ThinkingOrbsDemo/`、`Experiments/ThinkingOrbsWeb/` 与 `scripts/build-thinking-orbs.sh`，精简 `Package.swift` 与 `scripts/build-app.sh`。

---

## 4. 归档时验证状态

- **自动化测试**：`swift test` 全量 **107/107 通过**（含 Core 状态机、本地化、反馈策略与宿主 SwiftUI 弹窗布局回归测试）。
- **Release 构建与签名**：`./scripts/build-app.sh` 构建通过，`codesign --verify --deep --strict` 校验有效。
- **本机部署**：已安装至 `/Applications/MeiniuTodo.app` 并添加到 macOS 系统登录项。

---

## 5. 未来重启开发指南

如后续需要恢复开发或发布新版本，可按以下入口快速接手：

- **构建与测试**：
  ```bash
  swift test
  ./scripts/build-app.sh
  codesign --verify --deep --strict .build/MeiniuTodo.app
  ```
- **核心文档**：
  - 领域术语：`CONTEXT.md`
  - 架构决策：`docs/adr/0001-activity-detector-and-menu-bar-shell.md`
  - 弹窗验收：`docs/validation/menu-bar-popover.md`
  - 0.5 完整验收：`docs/acceptance/0.5-roadmap-completion.md`
- **待定/可选后续事项**（当前已冻结，不阻塞日常使用）：
  - 使用 Apple Icon Composer 进一步打磨 `.icon` 正式应用图标。
  - 若计划对外分发，可补充 Developer ID 签名、Notarization 与 DMG/Homebrew 打包流程。
