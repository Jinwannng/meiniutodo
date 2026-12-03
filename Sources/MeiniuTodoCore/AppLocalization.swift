import Foundation

public enum AppLanguage: String, CaseIterable, Equatable, Identifiable, Sendable {
    case english
    case simplifiedChinese

    public var id: Self { self }

    public var displayName: String {
        switch self {
        case .english:
            return "English"
        case .simplifiedChinese:
            return "简体中文"
        }
    }
}

public enum AppLanguageKey {
    public static let selectedLanguage = "meiniuTodo.app.language"
}

public struct UserDefaultsAppLanguageStore {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> AppLanguage {
        guard let rawValue = defaults.string(
            forKey: AppLanguageKey.selectedLanguage
        ) else {
            return .english
        }
        return AppLanguage(rawValue: rawValue) ?? .english
    }

    public func save(_ language: AppLanguage) {
        defaults.set(
            language.rawValue,
            forKey: AppLanguageKey.selectedLanguage
        )
    }
}

public enum AppTextKey: Sendable {
    case panel
    case timing
    case settings
    case activity
    case settingsSectionTiming
    case settingsSectionFeedback
    case settingsSectionGeneral
    case sessionDuration
    case activationWindow
    case awayGracePeriod
    case timingNote
    case timingHelp
    case quickPresets
    case autoStart
    case showRemainingTime
    case showSessionHUD
    case notificationDelivery
    case showAutomaticStartHUD
    case hudPosition
    case hudDuration
    case recentOutcomeMarker
    case finalWarning
    case soundMode
    case soundOff
    case soundSystemDefault
    case soundMeiniuSignature
    case soundVolume
    case previewSound
    case enableEndReminders
    case reminderHelp
    case language
    case launchAtLogin
    case activityPrivacyNote
    case passiveMediaAssistance
    case passiveMediaAssistanceNote
    case passiveMediaSupporting
    case howItWorks
    case requestingNotificationPermission
    case notificationsDisabled
    case loginApprovalRequired
    case loginItemUnavailable
    case loginItemStatusUnavailable
    case loginItemUpdateFailed
    case about
    case quit
    case startSession
    case stopSession
}

public struct LocalizedReminder: Equatable, Sendable {
    public let title: String
    public let body: String

    public init(title: String, body: String) {
        self.title = title
        self.body = body
    }
}

public struct LocalizedSessionHUD: Equatable, Sendable {
    public let title: String
    public let detail: String

    public init(title: String, detail: String) {
        self.title = title
        self.detail = detail
    }
}

public struct AppLocalization: Equatable, Sendable {
    public let language: AppLanguage

    public init(language: AppLanguage) {
        self.language = language
    }

    public subscript(key: AppTextKey) -> String {
        switch language {
        case .english:
            return english(key)
        case .simplifiedChinese:
            return simplifiedChinese(key)
        }
    }

    public func sessionState(_ state: SessionState) -> String {
        switch (language, state) {
        case (.english, .waiting): return "Waiting"
        case (.english, .qualifying): return "Qualifying"
        case (.english, .running): return "Running"
        case (.english, .awayGrace): return "Away Grace"
        case (.simplifiedChinese, .waiting): return "等待"
        case (.simplifiedChinese, .qualifying): return "确认活动"
        case (.simplifiedChinese, .running): return "专注中"
        case (.simplifiedChinese, .awayGrace): return "离开宽限"
        }
    }

    public func sessionOutcome(_ outcome: SessionOutcome) -> String {
        switch (language, outcome) {
        case (.english, .completed): return "Completed"
        case (.english, .away): return "Away"
        case (.english, .cancelled): return "Cancelled"
        case (.simplifiedChinese, .completed): return "已完成"
        case (.simplifiedChinese, .away): return "因离开结束"
        case (.simplifiedChinese, .cancelled): return "已取消"
        }
    }

    public func lastSession(_ outcome: SessionOutcome) -> String {
        switch language {
        case .english:
            return "Last Session: \(sessionOutcome(outcome))"
        case .simplifiedChinese:
            return "上次专注：\(sessionOutcome(outcome))"
        }
    }

    public func sessionExplanation(
        state: SessionState,
        startMode: SessionStartMode?
    ) -> String {
        switch (language, state, startMode) {
        case (.english, .running, .automatic):
            return "Started automatically after the Activation Window."
        case (.english, .running, _):
            return "Started manually and counting down."
        case (.english, .awayGrace, _):
            return "Input paused; the original Session deadline still applies."
        case (.english, .qualifying, _):
            return "Activity is being confirmed before automatic start."
        case (.english, .waiting, _):
            return "No Session is running."
        case (.simplifiedChinese, .running, .automatic):
            return "达到启动确认时长后自动开始。"
        case (.simplifiedChinese, .running, _):
            return "手动开始，正在按原定截止时间倒计时。"
        case (.simplifiedChinese, .awayGrace, _):
            return "输入已暂停，原专注截止时间仍然有效。"
        case (.simplifiedChinese, .qualifying, _):
            return "正在确认持续活动，尚未自动开始。"
        case (.simplifiedChinese, .waiting, _):
            return "当前没有进行中的专注。"
        }
    }

    public func activityStreak(_ duration: TimeInterval) -> String {
        switch language {
        case .english:
            return "Current Activity: \(self.duration(duration))"
        case .simplifiedChinese:
            return "当前连续活动：\(self.duration(duration))"
        }
    }

    public func extendSession(minutes: Int) -> String {
        switch language {
        case .english: return "+\(minutes) min"
        case .simplifiedChinese: return "延长 \(minutes) 分钟"
        }
    }

    public func hudPosition(_ position: SessionHUDPosition) -> String {
        switch (language, position) {
        case (.english, .bottom): return "Bottom"
        case (.english, .top): return "Top"
        case (.simplifiedChinese, .bottom): return "底部"
        case (.simplifiedChinese, .top): return "顶部"
        }
    }

    public func hudDuration(_ duration: SessionHUDDuration) -> String {
        switch (language, duration) {
        case (.english, .short): return "Short"
        case (.english, .standard): return "Standard"
        case (.english, .long): return "Long"
        case (.simplifiedChinese, .short): return "短"
        case (.simplifiedChinese, .standard): return "标准"
        case (.simplifiedChinese, .long): return "长"
        }
    }

    public func notificationDelivery(
        _ delivery: SessionNotificationDelivery
    ) -> String {
        switch (language, delivery) {
        case (.english, .hud): return "HUD"
        case (.english, .notificationCenter): return "Notification Center"
        case (.simplifiedChinese, .hud): return "HUD"
        case (.simplifiedChinese, .notificationCenter): return "通知中心"
        }
    }

    public func dailySummary(_ summary: DailySessionSummary) -> String {
        if summary.completedCount == 0
            && summary.awayCount == 0
            && summary.cancelledCount == 0 {
            switch language {
            case .english:
                return "Today: no Sessions yet"
            case .simplifiedChinese:
                return "今日暂无专注记录"
            }
        }

        switch language {
        case .english:
            var parts = [
                "Today: \(summary.completedCount) completed "
                    + "(\(duration(summary.completedDuration)))"
            ]
            if summary.awayCount > 0 {
                parts.append("\(summary.awayCount) away")
            }
            if summary.cancelledCount > 0 {
                parts.append("\(summary.cancelledCount) cancelled")
            }
            return parts.joined(separator: ", ")
        case .simplifiedChinese:
            var parts = [
                "今日：完成 \(summary.completedCount) 次"
                    + "（\(duration(summary.completedDuration))）"
            ]
            if summary.awayCount > 0 {
                parts.append("离开 \(summary.awayCount) 次")
            }
            if summary.cancelledCount > 0 {
                parts.append("取消 \(summary.cancelledCount) 次")
            }
            return parts.joined(separator: "，")
        }
    }

    public func recentOutcomeDetail(_ outcome: RecentSessionOutcome) -> String {
        let recovered: String
        switch (language, outcome.deliveryContext) {
        case (.english, .live): recovered = ""
        case (.english, .recovered): recovered = " · recovered after relaunch"
        case (.simplifiedChinese, .live): recovered = ""
        case (.simplifiedChinese, .recovered): recovered = " · 重启后恢复确认"
        }
        switch language {
        case .english:
            return "Last: \(sessionOutcome(outcome.outcome)), "
                + "\(duration(outcome.actualDuration))\(recovered)"
        case .simplifiedChinese:
            return "上次：\(sessionOutcome(outcome.outcome))，"
                + "\(duration(outcome.actualDuration))\(recovered)"
        }
    }

    public func menuBarCountdown(remaining: String) -> String {
        remaining
    }

    public func recentOutcome(
        _ stateTitle: String,
        outcome: SessionOutcome
    ) -> String {
        switch (language, outcome) {
        case (.english, .completed):
            return "\(stateTitle) · Last completed"
        case (.english, .away):
            return "\(stateTitle) · Last ended away"
        case (.english, .cancelled):
            return stateTitle
        case (.simplifiedChinese, .completed):
            return "\(stateTitle) · 上次已完成"
        case (.simplifiedChinese, .away):
            return "\(stateTitle) · 上次因离开结束"
        case (.simplifiedChinese, .cancelled):
            return stateTitle
        }
    }

    public func soundMode(_ mode: SessionSoundMode) -> String {
        switch (language, mode) {
        case (.english, .off): return self[.soundOff]
        case (.english, .systemDefault): return self[.soundSystemDefault]
        case (.english, .meiniuSignature): return self[.soundMeiniuSignature]
        case (.simplifiedChinese, .off): return self[.soundOff]
        case (.simplifiedChinese, .systemDefault): return self[.soundSystemDefault]
        case (.simplifiedChinese, .meiniuSignature):
            return self[.soundMeiniuSignature]
        }
    }

    public func sessionHUD(
        _ kind: SessionHUDKind,
        actualDuration: TimeInterval? = nil,
        continuity: SessionContinuity? = nil,
        copySeed: UUID? = nil
    ) -> LocalizedSessionHUD {
        let alternateCopy = copySeed.map(Self.usesAlternateCopy) ?? false
        switch (language, kind) {
        case (.english, .started):
            return LocalizedSessionHUD(
                title: "Session Started",
                detail: "Your focus time is underway."
            )
        case (.english, .cancelled):
            return LocalizedSessionHUD(
                title: "Session Cancelled",
                detail: "Ready when you want to begin again."
            )
        case (.english, .completed):
            return LocalizedSessionHUD(
                title: "Session Completed",
                detail: englishEndDetail(
                    actualDuration,
                    fallback: "This Session has ended.",
                    alternate: alternateCopy
                )
            )
        case (.english, .away):
            return LocalizedSessionHUD(
                title: "Session Ended While Away",
                detail: englishEndDetail(
                    actualDuration,
                    fallback: "This Session ended while you were away.",
                    alternate: alternateCopy
                )
            )
        case (.english, .returnedAfterAway):
            return LocalizedSessionHUD(
                title: "Welcome Back",
                detail: englishEndDetail(
                    actualDuration,
                    fallback: "The last Session ended while you were away."
                )
            )
        case (.simplifiedChinese, .started):
            return LocalizedSessionHUD(
                title: "专注已开始",
                detail: "本次专注正在进行。"
            )
        case (.simplifiedChinese, .cancelled):
            return LocalizedSessionHUD(
                title: "专注已取消",
                detail: "准备好后可以再次开始。"
            )
        case (.simplifiedChinese, .completed):
            return LocalizedSessionHUD(
                title: "本次专注已完成",
                detail: chineseEndDetail(
                    actualDuration,
                    fallback: "本次专注已经结束。",
                    alternate: alternateCopy
                )
            )
        case (.simplifiedChinese, .away):
            return LocalizedSessionHUD(
                title: "本次专注因离开结束",
                detail: chineseEndDetail(
                    actualDuration,
                    fallback: "本次专注因离开结束。",
                    alternate: alternateCopy
                )
            )
        case (.simplifiedChinese, .returnedAfterAway):
            return LocalizedSessionHUD(
                title: "你已回来",
                detail: chineseEndDetail(
                    actualDuration,
                    fallback: "上一段专注因离开结束。"
                )
            )
        }
    }

    public func duration(_ seconds: TimeInterval) -> String {
        let totalSeconds = max(0, Int(seconds.rounded()))
        let minutes = totalSeconds / 60
        let remainingSeconds = totalSeconds % 60

        switch language {
        case .english:
            if remainingSeconds == 0 {
                return "\(minutes) min"
            }
            return "\(totalSeconds) sec"
        case .simplifiedChinese:
            if remainingSeconds == 0 {
                return "\(minutes) 分钟"
            }
            return "\(totalSeconds) 秒"
        }
    }

    public func activityStatus(isActive: Bool) -> String {
        switch language {
        case .english:
            return isActive ? "Activity" : "Waiting"
        case .simplifiedChinese:
            return isActive ? "活动中" : "等待"
        }
    }

    public func inputAge(_ age: TimeInterval?) -> String {
        guard let age else {
            switch language {
            case .english: return "No qualifying input observed"
            case .simplifiedChinese: return "尚未检测到有效输入"
            }
        }

        switch language {
        case .english:
            return "Last qualifying input: \(englishAge(age)) ago"
        case .simplifiedChinese:
            return "距上次有效输入：\(chineseAge(age))"
        }
    }

    public func lifecycle(_ signal: SystemSignal) -> String {
        switch (language, signal) {
        case (.english, .systemWillSleep): return "System is going to sleep"
        case (.english, .systemDidWake): return "System woke"
        case (.english, .screensDidSleep): return "Display is asleep"
        case (.english, .screensDidWake): return "Display woke"
        case (.english, .sessionDidResignActive):
            return "User session became inactive"
        case (.english, .sessionDidBecomeActive):
            return "User session became active"
        case (.simplifiedChinese, .systemWillSleep): return "系统即将睡眠"
        case (.simplifiedChinese, .systemDidWake): return "系统已唤醒"
        case (.simplifiedChinese, .screensDidSleep): return "显示器已睡眠"
        case (.simplifiedChinese, .screensDidWake): return "显示器已唤醒"
        case (.simplifiedChinese, .sessionDidResignActive):
            return "用户会话已变为非活动"
        case (.simplifiedChinese, .sessionDidBecomeActive):
            return "用户会话已恢复活动"
        }
    }

    public func reminder(
        _ reminder: SessionEndReminder,
        actualDuration: TimeInterval? = nil
    ) -> LocalizedReminder {
        switch (language, reminder) {
        case (.english, .completed):
            return LocalizedReminder(
                title: "Session completed",
                body: englishReminderBody(
                    actualDuration,
                    fallback: "Your Session has ended."
                )
            )
        case (.english, .away):
            return LocalizedReminder(
                title: "Session ended because you were away",
                body: englishAwayReminderBody(
                    actualDuration,
                    fallback: "The Away Grace Period elapsed before you returned."
                )
            )
        case (.simplifiedChinese, .completed):
            return LocalizedReminder(
                title: "专注已完成",
                body: chineseEndDetail(
                    actualDuration,
                    fallback: "本次专注已经结束。"
                )
            )
        case (.simplifiedChinese, .away):
            return LocalizedReminder(
                title: "专注因离开而结束",
                body: chineseAwayReminderBody(
                    actualDuration,
                    fallback: "你未在离开宽限期内返回。"
                )
            )
        }
    }

    public func durationUnit(_ unit: DurationInputUnit) -> String {
        switch (language, unit) {
        case (.english, .minutes): return "min"
        case (.english, .seconds): return "sec"
        case (.simplifiedChinese, .minutes): return "分钟"
        case (.simplifiedChinese, .seconds): return "秒"
        }
    }

    public func durationInputError(
        _ error: DurationInputError,
        range: ClosedRange<TimeInterval>
    ) -> String {
        switch (language, error) {
        case (.english, .empty):
            return "Enter a duration."
        case (.english, .malformed):
            return "Use a number or 45m, 30s, or 1m30s."
        case (.english, .outOfRange):
            return "Use a value from \(duration(range.lowerBound)) to \(duration(range.upperBound))."
        case (.simplifiedChinese, .empty):
            return "请输入时长。"
        case (.simplifiedChinese, .malformed):
            return "请输入数字，或使用 45m、30s、1m30s。"
        case (.simplifiedChinese, .outOfRange):
            return "请输入 \(duration(range.lowerBound)) 至 \(duration(range.upperBound)) 之间的值。"
        }
    }

    private func english(_ key: AppTextKey) -> String {
        switch key {
        case .panel: return "Panel"
        case .timing: return "Timing"
        case .settings: return "Settings"
        case .activity: return "Activity"
        case .settingsSectionTiming: return "Timing & Menu Bar"
        case .settingsSectionFeedback: return "Feedback & Sound"
        case .settingsSectionGeneral: return "General"
        case .sessionDuration: return "Session Duration"
        case .activationWindow: return "Activation Window"
        case .awayGracePeriod: return "Away Grace Period"
        case .timingNote:
            return "Activity for the Activation Window starts a Session. "
                + "Return within Away Grace to keep it; otherwise it ends as Away."
        case .timingHelp: return "Timing information"
        case .quickPresets: return "Quick presets"
        case .autoStart: return "Start Sessions automatically"
        case .showRemainingTime: return "Show remaining time in menu bar"
        case .showSessionHUD: return "Show Session HUD"
        case .notificationDelivery: return "Notifications"
        case .showAutomaticStartHUD: return "Show automatic start HUD"
        case .hudPosition: return "HUD position"
        case .hudDuration: return "HUD duration"
        case .recentOutcomeMarker: return "Show recent outcome marker"
        case .finalWarning: return "Tint the final two minutes"
        case .soundMode: return "Sound"
        case .soundOff: return "Off"
        case .soundSystemDefault: return "System default"
        case .soundMeiniuSignature: return "Meiniu signature"
        case .soundVolume: return "Sound volume"
        case .previewSound: return "Preview"
        case .enableEndReminders: return "Enable end reminders"
        case .reminderHelp:
            return "Notification permission is requested only after reminders are enabled."
        case .language: return "Language"
        case .launchAtLogin: return "Launch at login"
        case .activityPrivacyNote:
            return "Activity means recent keyboard, mouse, or scroll input. "
                + "Only elapsed time is checked; input content is never recorded."
        case .passiveMediaAssistance:
            return "Experimental passive-media assistance"
        case .passiveMediaAssistanceNote:
            return "During a Session only, aggregate display-sleep prevention "
                + "may support continuity. It never starts a Session or reads app identity."
        case .passiveMediaSupporting:
            return "Passive media is supporting this Session"
        case .howItWorks: return "How MeiniuTodo works"
        case .requestingNotificationPermission:
            return "Requesting notification permission…"
        case .notificationsDisabled:
            return "Notifications are disabled in System Settings."
        case .loginApprovalRequired:
            return "Approval is required in System Settings."
        case .loginItemUnavailable:
            return "The login item is unavailable for this app bundle."
        case .loginItemStatusUnavailable:
            return "The login item status is unavailable."
        case .loginItemUpdateFailed:
            return "Unable to update the login item."
        case .about: return "About MeiniuTodo"
        case .quit: return "Quit MeiniuTodo"
        case .startSession: return "Start Session"
        case .stopSession: return "Stop Session"
        }
    }

    private func simplifiedChinese(_ key: AppTextKey) -> String {
        switch key {
        case .panel: return "面板"
        case .timing: return "计时"
        case .settings: return "设置"
        case .activity: return "活动"
        case .settingsSectionTiming: return "计时与菜单栏"
        case .settingsSectionFeedback: return "提醒与声音"
        case .settingsSectionGeneral: return "通用"
        case .sessionDuration: return "专注时长"
        case .activationWindow: return "启动确认时长"
        case .awayGracePeriod: return "离开宽限期"
        case .timingNote:
            return "持续活动达到启动确认时长后会开始专注。"
                + "在离开宽限期内返回可继续本次专注，否则将因离开而结束。"
        case .timingHelp: return "计时说明"
        case .quickPresets: return "快捷时长"
        case .autoStart: return "自动开始专注"
        case .showRemainingTime: return "在菜单栏显示剩余时间"
        case .showSessionHUD: return "显示专注 HUD"
        case .notificationDelivery: return "通知方式"
        case .showAutomaticStartHUD: return "显示自动开始 HUD"
        case .hudPosition: return "HUD 位置"
        case .hudDuration: return "HUD 展示时长"
        case .recentOutcomeMarker: return "显示最近结果标记"
        case .finalWarning: return "最后两分钟使用提示色"
        case .soundMode: return "提示音"
        case .soundOff: return "关闭"
        case .soundSystemDefault: return "系统默认"
        case .soundMeiniuSignature: return "Meiniu 声音"
        case .soundVolume: return "声音音量"
        case .previewSound: return "试听"
        case .enableEndReminders: return "启用结束提醒"
        case .reminderHelp: return "仅在启用提醒后请求系统通知权限。"
        case .language: return "语言"
        case .launchAtLogin: return "登录时启动"
        case .activityPrivacyNote:
            return "活动指最近的键盘、鼠标或滚动输入。"
                + "应用只检查经过时间，绝不会记录输入内容。"
        case .passiveMediaAssistance: return "实验性被动媒体辅助"
        case .passiveMediaAssistanceNote:
            return "仅在专注进行中，系统级“阻止显示器休眠”状态可辅助连续性判断；"
                + "它不会启动专注，也不会读取 App 身份。"
        case .passiveMediaSupporting: return "被动媒体正在辅助本次专注"
        case .howItWorks: return "MeiniuTodo 的工作方式"
        case .requestingNotificationPermission: return "正在请求通知权限…"
        case .notificationsDisabled: return "通知已在系统设置中关闭。"
        case .loginApprovalRequired: return "需要在系统设置中批准。"
        case .loginItemUnavailable: return "当前应用包无法使用登录项。"
        case .loginItemStatusUnavailable: return "无法获取登录项状态。"
        case .loginItemUpdateFailed: return "无法更新登录启动设置。"
        case .about: return "关于 MeiniuTodo"
        case .quit: return "退出 MeiniuTodo"
        case .startSession: return "开始专注"
        case .stopSession: return "停止专注"
        }
    }

    private func englishAge(_ age: TimeInterval) -> String {
        if age < 1 { return "less than 1 second" }
        let seconds = Int(age.rounded())
        return seconds == 1 ? "1 second" : "\(seconds) seconds"
    }

    private func chineseAge(_ age: TimeInterval) -> String {
        if age < 1 { return "不到 1 秒" }
        return "\(Int(age.rounded())) 秒"
    }

    private func englishEndDetail(
        _ actualDuration: TimeInterval?,
        fallback: String,
        alternate: Bool = false
    ) -> String {
        guard let actualDuration else { return fallback }
        if alternate {
            return "Session duration: \(englishDurationPhrase(actualDuration))."
        }
        return "This Session lasted \(englishDurationPhrase(actualDuration))."
    }

    private func chineseEndDetail(
        _ actualDuration: TimeInterval?,
        fallback: String,
        alternate: Bool = false
    ) -> String {
        guard let actualDuration else { return fallback }
        if alternate {
            return "本次专注持续 \(chineseDurationPhrase(actualDuration))。"
        }
        return "本次专注共 \(chineseDurationPhrase(actualDuration))。"
    }

    private static func usesAlternateCopy(_ id: UUID) -> Bool {
        guard let firstByte = id.uuidString.utf8.first else { return false }
        return firstByte % 2 == 1
    }

    private func englishReminderBody(
        _ actualDuration: TimeInterval?,
        fallback: String
    ) -> String {
        guard let actualDuration else { return fallback }
        return "Your Session lasted \(englishDurationPhrase(actualDuration))."
    }

    private func englishAwayReminderBody(
        _ actualDuration: TimeInterval?,
        fallback: String
    ) -> String {
        guard let actualDuration else { return fallback }
        return "Your Session ended while you were away after \(englishDurationPhrase(actualDuration))."
    }

    private func chineseAwayReminderBody(
        _ actualDuration: TimeInterval?,
        fallback: String
    ) -> String {
        guard let actualDuration else { return fallback }
        return "本次专注因离开结束，共 \(chineseDurationPhrase(actualDuration))。"
    }

    private func englishDurationPhrase(_ seconds: TimeInterval) -> String {
        let totalSeconds = max(0, Int(seconds.rounded()))
        let minutes = totalSeconds / 60
        let remainingSeconds = totalSeconds % 60

        if remainingSeconds == 0 {
            return minutes == 1 ? "1 minute" : "\(minutes) minutes"
        }
        if minutes == 0 {
            return totalSeconds == 1
                ? "1 second"
                : "\(totalSeconds) seconds"
        }
        let minutePart = minutes == 1 ? "1 minute" : "\(minutes) minutes"
        let secondPart = remainingSeconds == 1
            ? "1 second"
            : "\(remainingSeconds) seconds"
        return "\(minutePart) \(secondPart)"
    }

    private func chineseDurationPhrase(_ seconds: TimeInterval) -> String {
        let totalSeconds = max(0, Int(seconds.rounded()))
        let minutes = totalSeconds / 60
        let remainingSeconds = totalSeconds % 60

        if remainingSeconds == 0 {
            return "\(minutes) 分钟"
        }
        if minutes == 0 {
            return "\(totalSeconds) 秒"
        }
        return "\(minutes) 分钟 \(remainingSeconds) 秒"
    }
}
