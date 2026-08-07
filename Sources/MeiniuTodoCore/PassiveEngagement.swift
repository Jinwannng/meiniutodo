import Foundation
import IOKit.pwr_mgt

/// Aggregate, process-agnostic power assertion evidence. The app never asks
/// which process owns an assertion.
public struct PassiveEngagementEvidence: Equatable, Sendable {
    public let preventsUserIdleDisplaySleep: Bool
    public let preventsUserIdleSystemSleep: Bool

    public init(
        preventsUserIdleDisplaySleep: Bool,
        preventsUserIdleSystemSleep: Bool
    ) {
        self.preventsUserIdleDisplaySleep = preventsUserIdleDisplaySleep
        self.preventsUserIdleSystemSleep = preventsUserIdleSystemSleep
    }

    /// Display-sleep prevention is the only assertion strong enough to support
    /// an existing Session. System-sleep prevention alone commonly represents
    /// downloads or `caffeinate` and is deliberately ignored.
    public var supportsSessionContinuity: Bool {
        preventsUserIdleDisplaySleep
    }

    public static let none = Self(
        preventsUserIdleDisplaySleep: false,
        preventsUserIdleSystemSleep: false
    )
}

public protocol PassiveEngagementEvidenceSource: Sendable {
    func currentEvidence() -> PassiveEngagementEvidence
}

/// Reads only the aggregate assertion status exposed by IOPM. It does not
/// enumerate assertions, owning processes, applications, or media.
public struct IOPMPassiveEngagementEvidenceSource:
    PassiveEngagementEvidenceSource {
    public init() {}

    public func currentEvidence() -> PassiveEngagementEvidence {
        var unmanagedStatus: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsStatus(&unmanagedStatus) == kIOReturnSuccess,
              let unmanagedStatus else {
            return .none
        }

        let status = unmanagedStatus.takeRetainedValue() as NSDictionary
        return PassiveEngagementEvidence(
            preventsUserIdleDisplaySleep: Self.isAsserted(
                "PreventUserIdleDisplaySleep",
                in: status
            ),
            preventsUserIdleSystemSleep: Self.isAsserted(
                "PreventUserIdleSystemSleep",
                in: status
            )
        )
    }

    private static func isAsserted(
        _ key: String,
        in status: NSDictionary
    ) -> Bool {
        (status[key] as? NSNumber)?.intValue ?? 0 > 0
    }
}
