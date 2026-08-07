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

private struct ThinkingOrbWebConfiguration: Equatable {
    let state: ThinkingOrbWebState
    let size: Int
    let speed: Double
    let theme: ThinkingOrbWebTheme
}

struct ThinkingOrbWebView: NSViewRepresentable {
    private static let readyHandlerName = "thinkingOrbsReady"

    let state: ThinkingOrbWebState
    let size: Int
    let speed: Double
    let theme: ThinkingOrbWebTheme

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.suppressesIncrementalRendering = false
        configuration.userContentController.add(
            context.coordinator,
            name: Self.readyHandlerName
        )

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.underPageBackgroundColor = .clear
        webView.setValue(false, forKey: "drawsBackground")
        webView.navigationDelegate = context.coordinator
        context.coordinator.attach(to: webView)
        context.coordinator.update(to: webConfiguration)
        load(
            webConfiguration,
            into: webView,
            resourceRootURL: Self.resourceRootURL
        )
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        context.coordinator.update(to: webConfiguration)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    static func dismantleNSView(
        _ webView: WKWebView,
        coordinator: Coordinator
    ) {
        webView.stopLoading()
        webView.navigationDelegate = nil
        webView.configuration.userContentController
            .removeScriptMessageHandler(forName: readyHandlerName)
        coordinator.detach()
    }

    private var webConfiguration: ThinkingOrbWebConfiguration {
        ThinkingOrbWebConfiguration(
            state: state,
            size: size,
            speed: speed,
            theme: theme
        )
    }

    private func load(
        _ configuration: ThinkingOrbWebConfiguration,
        into webView: WKWebView,
        resourceRootURL: URL?
    ) {
        guard let rootURL = resourceRootURL else { return }

        let indexURL = rootURL.appendingPathComponent("index.html")
        var components = URLComponents(
            url: indexURL,
            resolvingAgainstBaseURL: false
        )
        components?.queryItems = [
            URLQueryItem(
                name: "state",
                value: configuration.state.rawValue
            ),
            URLQueryItem(name: "size", value: String(configuration.size)),
            URLQueryItem(
                name: "speed",
                value: String(configuration.speed)
            ),
            URLQueryItem(
                name: "theme",
                value: configuration.theme.rawValue
            ),
        ]

        guard let requestedURL = components?.url else { return }
        webView.loadFileURL(requestedURL, allowingReadAccessTo: rootURL)
    }

    private static var resourceRootURL: URL? {
        Bundle.main.url(
            forResource: "ThinkingOrbsDemo",
            withExtension: nil
        ) ?? Bundle.module.url(
            forResource: "ThinkingOrbsDemo",
            withExtension: nil
        )
    }

    final class Coordinator: NSObject,
        WKNavigationDelegate,
        WKScriptMessageHandler {
        private weak var webView: WKWebView?
        private var desiredConfiguration: ThinkingOrbWebConfiguration?
        private var appliedConfiguration: ThinkingOrbWebConfiguration?
        private var isReady = false

        func attach(to webView: WKWebView) {
            self.webView = webView
        }

        func detach() {
            webView = nil
            desiredConfiguration = nil
            appliedConfiguration = nil
            isReady = false
        }

        fileprivate func update(to configuration: ThinkingOrbWebConfiguration) {
            desiredConfiguration = configuration
            applyDesiredConfigurationIfReady()
        }

        func webView(
            _: WKWebView,
            didStartProvisionalNavigation _: WKNavigation!
        ) {
            isReady = false
            appliedConfiguration = nil
        }

        func webView(
            _: WKWebView,
            didFail _: WKNavigation!,
            withError _: Error
        ) {
            isReady = false
            appliedConfiguration = nil
        }

        func webView(
            _: WKWebView,
            didFailProvisionalNavigation _: WKNavigation!,
            withError _: Error
        ) {
            isReady = false
            appliedConfiguration = nil
        }

        func userContentController(
            _: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard message.name == ThinkingOrbWebView.readyHandlerName else {
                return
            }

            isReady = true
            applyDesiredConfigurationIfReady()
        }

        private func applyDesiredConfigurationIfReady() {
            guard isReady,
                  let webView,
                  let desiredConfiguration,
                  desiredConfiguration != appliedConfiguration else {
                return
            }

            appliedConfiguration = desiredConfiguration
            let script = """
            window.MeiniuThinkingOrbs?.update({
              state: '\(desiredConfiguration.state.rawValue)',
              size: \(desiredConfiguration.size),
              speed: \(desiredConfiguration.speed),
              theme: '\(desiredConfiguration.theme.rawValue)'
            });
            """
            webView.evaluateJavaScript(script) { [weak self] _, error in
                guard error != nil,
                      self?.appliedConfiguration == desiredConfiguration else {
                    return
                }
                self?.appliedConfiguration = nil
            }
        }
    }
}
