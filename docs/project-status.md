# MeiniuTodo 项目状态

> 开发进程与归档记录：[Development Progress & Archive](development-progress.md)
> 历史验收文档：[0.5.0 Roadmap Completion](acceptance/0.5-roadmap-completion.md)

最后更新：2026-12-05

## 当前结论

MeiniuTodo 已完成 `0.5.0` 路线图及归档前收尾优化（原生 `NSPopover` 排版收紧、「活动」页精简、全生命周期提示音与 `ThinkingOrbs` 废弃实验清理），当前状态为 **archived（阶段性开发结束，暂时归档）**。全量自动测试（107/107）、Release 构建、ad-hoc 签名、本机 `/Applications/MeiniuTodo.app` 安装与开机自启均已完成。

## 进度概览

| 领域 | 状态 | 说明 |
| --- | --- | --- |
| 原生菜单栏与 Activity 检测 | 已完成 | 本地 elapsed-time 信号，无输入内容采集 |
| Session lifecycle 与恢复 | 已完成 | deadline/Away Grace、suppression、exactly-once |
| 0.2.1 Boundary Correctness | 已完成 | 完成/离开 HUD、声音授权、可键入时长设置 |
| 0.3 Meiniu Signal | 已完成 | 统一事件反馈、HUD、声音、通知、最近结果 |
| 0.4 Explainable Autopilot | 已完成 | 状态解释、streak、return receipt、Extend |
| 0.5 Calm Controls | 已完成 | 预设、URL scheme、今日摘要、HUD 设置 |
| 0.5.0 自动验证 | 已完成 | 107 tests、Release build、签名、启动 smoke |
| 0.5.0 人工验收 | 待验收 | 见顶部固定的当前验收文档 |

## 产品契约

- 原生 macOS 14+ 菜单栏 app，仅使用 Apple frameworks。
- 默认 Session 40 分钟、Activation Window 1 分钟、Away Grace 1 分钟。
- Session deadline 与 away deadline 同时到达时，以 `completed` 为准。
- 运行中设置变更只影响下一次 Session；Extend 只改 Session deadline，
  总时长上限 180 分钟，不修改 away deadline。
- 结束反馈在 HUD 与 Notification Center 之间二选一；通知权限被拒绝时回退
  HUD。
- completed 可使用系统默认声音或 Meiniu Signature；away 和 cancelled 默认无声。
- 恢复不展示陈旧 HUD；Away return receipt 最多保留 12 小时且只消费一次。
- 今日摘要只保存当天聚合值，不保存事件历史。
- 右键菜单只展示状态、About、Quit；Session 操作保留在左键 popover。
- 数据本地保存；无账号、同步、analytics 或网络服务。

## 关键入口

- 当前验收：[0.5.0 Roadmap Completion](acceptance/0.5-roadmap-completion.md)
- Roadmap：`.scratch/menu-bar-session-mvp/roadmap.md`
- Issue 10：`.scratch/menu-bar-session-mvp/issues/10-boundary-correctness-0.2.1.md`
- 领域上下文：`CONTEXT.md`
- Activity 验证：`docs/validation/activity-detector.md`
- Passive engagement 验证：`docs/validation/passive-engagement.md`
- HUD 验证：`docs/validation/session-hud.md`

## 当前验证记录

- `swift test`：107/107 通过。
- `./scripts/build-app.sh`：Release 构建通过。
- bundle：`0.5.0 (5)`。
- ad-hoc code signature：有效。
- app launch 与 `meiniutodo://show` smoke：通过。
