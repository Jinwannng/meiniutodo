import AppKit
import SwiftUI
import WebKit

/// The experimental bridge keeps the published Thinking Orbs renderer intact
/// while the surrounding app remains a native SwiftUI/AppKit application.
enum ThinkingOrbWebState: String {
    case working
    case searching
    case solving
    case listening
    case connecting
    case weaving
    case composing
    case breathing
    case shaping
}

enum ThinkingOrbWebTheme: String {
    case light
    case dark
}

struct ThinkingOrbWebView: NSViewRepresentable {
    let state: ThinkingOrbWebState
    let size: Int
    let theme: ThinkingOrbWebTheme

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.suppressesIncrementalRendering = false

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.underPageBackgroundColor = .clear
        webView.setValue(false, forKey: "drawsBackground")
        load(
            state: state,
            size: size,
            theme: theme,
            into: webView,
            coordinator: context.coordinator
        )
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        guard context.coordinator.loadedState != state
            || context.coordinator.loadedSize != size
            || context.coordinator.loadedTheme != theme else {
            return
        }

        load(
            state: state,
            size: size,
            theme: theme,
            into: webView,
            coordinator: context.coordinator
        )
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    private func load(
        state: ThinkingOrbWebState,
        size: Int,
        theme: ThinkingOrbWebTheme,
        into webView: WKWebView,
        coordinator: Coordinator
    ) {
        guard let rootURL = Bundle.main.url(
            forResource: "ThinkingOrbsDemo",
            withExtension: nil
        ) ?? Bundle.module.url(
            forResource: "ThinkingOrbsDemo",
            withExtension: nil
        ) else {
            return
        }

        let indexURL = rootURL.appendingPathComponent("index.html")
        var components = URLComponents(
            url: indexURL,
            resolvingAgainstBaseURL: false
        )
        components?.queryItems = [
            URLQueryItem(name: "state", value: state.rawValue),
            URLQueryItem(name: "size", value: String(size)),
            URLQueryItem(name: "theme", value: theme.rawValue),
        ]

        guard let requestedURL = components?.url else { return }
        coordinator.loadedState = state
        coordinator.loadedSize = size
        coordinator.loadedTheme = theme
        webView.loadFileURL(requestedURL, allowingReadAccessTo: rootURL)
    }

    final class Coordinator: NSObject {
        var loadedState: ThinkingOrbWebState?
        var loadedSize: Int?
        var loadedTheme: ThinkingOrbWebTheme?
    }
}
