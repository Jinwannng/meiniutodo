# Focus Session Context

这个上下文定义应用如何把设备使用行为转化为可追踪的专注 session。

## Language

**Activity**：用户持续与设备交互的一段使用过程；超过配置的离开宽限期没有输入后，Activity 结束。
_Avoid_: 在线、活跃 session

**Activation Window**：开始 session 前，用来确认用户确实持续使用设备的时间窗口；默认是一分钟。
_Avoid_: 预热、等待时间

**Session**：由持续使用触发或用户手动开始的一段倒计时专注区间；默认时长为 40 分钟。
_Avoid_: Timer、任务、工作段

**Away Grace Period**：Session 进行中允许用户暂时离开的时间；宽限期内回来，Session 继续有效，宽限期结束则 Session 因离开而结束。
_Avoid_: 暂停、空闲时间

**Session Outcome**：Session 结束时的结果，包含完成、离开结束和手动取消。
_Avoid_: 状态码、结束类型
