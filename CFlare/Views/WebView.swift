//
//  WebView.swift
//  CFlare
//

import SwiftUI
import WebKit

struct WebView: NSViewRepresentable {

    let url: URL?

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.allowsBackForwardNavigationGestures = true

        return webView
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {
        guard let url = url else { return }
        let request = URLRequest(url: url)

        if nsView.url != url {
            nsView.load(request)
        }
    }
}
