# MeiniuTodo 项目状态

最后更新：2026-07-30

## 当前结论

MeiniuTodo 的 MVP 基础功能已经完成逐轮人工验收，当前版本进入
**0.2 Demo**。Activity 检测、Session 生命周期、自动开始、Away Grace、
重新 re-arm、设置持久化、结束提醒、异常恢复、中英文切换和 Session HUD
均已实现并验收。

当前仓库在 `feature/session-engine` 分支。GitHub remote 已配置为
`Jinwannng/meiniutodo.git`。

## 进度概览

| 领域 | 状态 | 说明 |
| --- | --- | --- |
| 产品方向与 MVP 边界 | 已完成 | 原生、轻量、静默、隐私优先；HUD 作为 0.2 Demo 能力加入 |
| Grill / 决策记录 | 已完成 | 见 `grill-log.md` 与 `PRD.md` |
| 仓库与 Codex agent 配置 | 已完成 | `AGENTS.md`、领域上下文、Issue 规范已建立 |
| Xcode 开发环境 | 已完成 | Xcode 26.6 安装在外置 SSD，并已设为当前工具链 |
| Issue 01 实现 | 已完成 | Activity 检测器、菜单栏 shell、Sandbox、测试和构建脚本 |
| Issue 01 真实设备验收 | 已完成 | 键鼠覆盖、权限、锁屏/睡眠和菜单栏刷新已逐轮验收 |
| SessionEngine | 已完成 | 注入时间的纯状态机、手动 Start/Stop、倒计时和菜单栏接入；Issue 02 |
| 自动启动与 Activation Window | 已完成 | Activity qualification、自动启动、重置、设置变更和 auto-start 开关；Issue 03 |
| Away Grace | 已完成 | 输入、锁屏、睡眠、deadline 优先级；Issue 04 |
| 设置与本地持久化 | 已完成 | 参数、launch at login、语言设置；Issue 06 |
| 结束通知 | 已完成 | 完成/离开通知、显式权限与中英文文案；Issue 07 |
| 异常恢复 | 已完成 | 最小快照、exactly-once、显式 Quit；Issue 08 |
| 0.2 Demo | 已完成 | 中英文切换、强化 Active/Inactive 状态图标 |
| Session HUD | 已完成 | 默认开启的启动/取消 Liquid Glass HUD；Issue 09 |

## 已实现内容

- Swift Package 原生 macOS 14+ app，仅使用 Apple frameworks。
- 使用 `NSStatusItem`、`NSPopover`、`LSUIElement` 和 `.accessory`
  activation policy，保持在菜单栏且不显示普通 Dock 图标。
- 使用 `CGEventSource.secondsSinceLastEventType` 查询最近输入的经过时间，不安装 event tap，不读取键值、指针位置、前台 app 或屏幕内容。
- 覆盖键盘按键、修饰键、鼠标移动/点击/拖拽和滚轮；约 1 Hz 轮询，timer tolerance 为 0.25 秒。
- 监听系统睡眠、屏幕睡眠和 session active/inactive 生命周期信号。
- `ActivityDetectorEvaluator` 作为确定性测试 seam，当前 5 个 XCTest 全部通过。
- App Sandbox entitlement、production build、ad-hoc 签名和启动存活检查已通过。
- 未引入第三方 runtime package、网络请求、analytics 或遥测。

## 已确认的产品契约

- 默认 Activation Window：1 分钟；连续使用达到窗口后静默自动开始 Session。
- 默认 Session：40 分钟。
- 默认 Away Grace Period：1 分钟。
- Session 进行中离开电脑后，倒计时继续；一分钟内回来，原 Session 和原 deadline 继续；达到离开宽限期则以 `away` 结束。
- Session deadline 与 away deadline 同时到达时，按 `completed` 处理。
- Session 完成或手动取消后，不因持续使用自动开启下一个 Session；必须先发生真实 Activity break，再次活动才会重新 qualification。手动 Start 始终可用。
- 不提供 pause/resume；开始时不通知；结束时才发送最小提醒。
- 通知权限仅在用户主动开启 reminders 时请求；拒绝通知不影响 Session 行为。
- 所有参数都应在 Settings 中可配置；运行中的 Session 使用开始时的 duration/Away Grace 快照。
- 数据只保存在本机；MVP 不做历史、统计、账号、同步、云端、网络或 analytics。

## TODO 与依赖顺序

### P0：完成 Issue 01 人工验收

按照 [`docs/validation/activity-detector.md`](validation/activity-detector.md) 执行并记录：

- Waiting 与 Activity 的菜单栏状态变化。
- 键盘、修饰键、鼠标移动/点击、滚轮输入覆盖。
- App Sandbox 下运行，不出现 Accessibility 权限请求，不记录输入内容。
- 锁屏/解锁、显示器睡眠/唤醒、系统睡眠/唤醒的状态与 lifecycle signal。
- 菜单栏刷新可靠性，以及五分钟 Waiting 状态下的 CPU/Energy Impact。
- 最终决定保留 `MenuBarExtra`，还是因真实问题切换到 `NSStatusItem`。

### P1：实现 MVP

依赖链如下：

```text
Issue 01 人工验收
        ↓
Issue 02 手动 Session lifecycle
        ↓
Issue 03 Activation Window 自动启动
        ↓
Issue 04 Away Grace（输入/锁屏/睡眠）
        ↓
Issue 05 新 Activity 后重新 arm
       ↙   ↓   ↘
Issue 06 设置与持久化   Issue 07 结束通知
       \   ↓   /
Issue 08 异常恢复与 exactly-once
```

- Issue 02：已建立注入时间的纯 `SessionEngine`，支持手动 Start/Stop、40 分钟倒计时、一次性 completed/cancelled outcome；菜单栏已接入状态、倒计时、Settings 和 Quit，并已完成目标 Mac 人工验收。
- Issue 03：已接入 Activity qualification，支持默认 1 分钟 Activation Window、活动中断重置、精确 deadline 自动启动、设置变更重启、UserDefaults 持久化和 auto-start 开关；菜单栏 Settings 已提供对应控件。
- Issue 04：已实现 Away Grace、原 deadline、输入返回、锁屏/睡眠边界和 completed-vs-away 判定；新增 Away Grace Period Settings 控件和 6 个边界/生命周期行为测试，并已完成目标 Mac 人工验收。
- Issue 05：已完成完成/取消后的 suppression、Activity break re-arm、手动 Start bypass 和 Away-ended re-arm 行为测试及目标 Mac 人工验收。
- Issue 06：实现 Settings、范围校验、UserDefaults 持久化、launch at login，以及运行中 Session 的 setting snapshot。
- Issue 07：实现本地完成/离开提醒、显式通知权限、permission denied 容错；不加入 HUD。
- Issue 08：实现最小 active snapshot、异常 relaunch 恢复、过期 outcome 与提醒 exactly once，以及显式 Quit 的 cancellation。

## MVP 之后

Issue 09 已加入默认开启的 Session HUD 与独立开关，并固定采用下方居中
placement、短时展示和轻量动画。后续仍可考虑自定义 placement、duration
和 animation；不加入自定义声音或通知 action。之后再考虑自动下一个
Session、break、快捷键、历史统计和导出。

## 关键记录入口

- 产品规格与用户故事：`.scratch/menu-bar-session-mvp/PRD.md`
- Grill log：`.scratch/menu-bar-session-mvp/grill-log.md`
- 领域上下文：`CONTEXT.md`
- 架构决策：`docs/adr/0001-activity-detector-and-menu-bar-shell.md`
- Issue 01 验收协议：`docs/validation/activity-detector.md`
- Issue 列表：`.scratch/menu-bar-session-mvp/issues/`

## 本地验证记录

- Xcode：26.6，build 17F113；Swift：6.3.3。
- Xcode 路径：`/Volumes/jinwanng Mac SSD 2T/XCODE/Xcode-26.6.0.app`。
- `swift test`：55/55 通过。
- `./scripts/build-app.sh`：通过。
- App Sandbox entitlement：已验证。
- ad-hoc code signature：已验证。
- app launch smoke check：已验证。

外置 SSD 必须保持挂载；如果它暂时不可用，需要重新选择本机有效的 Xcode developer directory。

## 本地提交

- `5685729 feat: validate native activity detection shell`
- `1a0c35e test: fix contradictory activity coverage assertion`
- `c21f036 feat: add deterministic manual session lifecycle`
