import Foundation

public enum ExternalSessionCommand: Equatable, Sendable {
    case start
    case stop
    case toggle
    case extend(minutes: Int)
    case show

    public init?(url: URL) {
        guard url.scheme?.lowercased() == "meiniutodo",
              let host = url.host?.lowercased(),
              url.user == nil,
              url.password == nil,
              url.port == nil,
              url.path.isEmpty,
              url.fragment == nil else {
            return nil
        }

        switch host {
        case "start":
            guard url.query == nil else { return nil }
            self = .start
        case "stop":
            guard url.query == nil else { return nil }
            self = .stop
        case "toggle":
            guard url.query == nil else { return nil }
            self = .toggle
        case "show":
            guard url.query == nil else { return nil }
            self = .show
        case "extend":
            guard let components = URLComponents(
                url: url,
                resolvingAgainstBaseURL: false
            ),
            let queryItems = components.queryItems,
            queryItems.count == 1,
            queryItems[0].name == "minutes",
            let value = queryItems[0].value,
            let minutes = Int(value),
            minutes == 5 || minutes == 10 else {
                return nil
            }
            self = .extend(minutes: minutes)
        default:
            return nil
        }
    }
}
