import SwiftUI
import Capacitor
import WebKit

public struct CapacitorView: UIViewControllerRepresentable {
    public func makeUIViewController(context: Context) -> CAPBridgeViewController {
        ThemedBridgeViewController()
    }

    public func updateUIViewController(_ vc: CAPBridgeViewController, context: Context) {}
}

/// Paints the native area behind the web page (status bar strip, overscroll)
/// in the colour of the theme the user picked, instead of the fixed launch blue.
/// The page sends its background colour through `window.webkit.messageHandlers.themeColor`.
class ThemedBridgeViewController: CAPBridgeViewController {
    private lazy var proxy = ThemeMessageProxy(owner: self)

    override func capacitorDidLoad() {
        super.capacitorDidLoad()
        guard let webView = webView else { return }
        // iOS 26 draws a tinted "scroll edge effect" under the status bar — turn it off,
        // the page's own sticky header already sits there.
        if #available(iOS 26.0, *) {
            webView.scrollView.topEdgeEffect.isHidden = true
            webView.scrollView.bottomEdgeEffect.isHidden = true
        }
        webView.configuration.userContentController.add(proxy, name: "themeColor")
    }

    fileprivate func apply(cssColor: String) {
        guard let color = UIColor(css: cssColor) else { return }
        view.backgroundColor = color
        webView?.backgroundColor = color
        webView?.scrollView.backgroundColor = color
        if #available(iOS 15.0, *) { webView?.underPageBackgroundColor = color }
    }
}

private final class ThemeMessageProxy: NSObject, WKScriptMessageHandler {
    weak var owner: ThemedBridgeViewController?
    init(owner: ThemedBridgeViewController) { self.owner = owner }
    func userContentController(_ c: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let s = message.body as? String else { return }
        DispatchQueue.main.async { self.owner?.apply(cssColor: s) }
    }
}

private extension UIColor {
    /// Accepts "rgb(r, g, b)", "rgba(r, g, b, a)" or "#rrggbb".
    convenience init?(css: String) {
        let s = css.trimmingCharacters(in: .whitespaces).lowercased()
        if s.hasPrefix("#"), s.count == 7, let v = Int(s.dropFirst(), radix: 16) {
            self.init(red: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255,
                      blue: CGFloat(v & 255) / 255, alpha: 1)
            return
        }
        guard let open = s.firstIndex(of: "("), let close = s.lastIndex(of: ")") else { return nil }
        let parts = s[s.index(after: open)..<close]
            .split(whereSeparator: { $0 == "," || $0 == " " || $0 == "/" })
            .compactMap { Double($0) }
        guard parts.count >= 3 else { return nil }
        if parts.count >= 4 && parts[3] == 0 { return nil } // transparent
        self.init(red: CGFloat(parts[0] / 255), green: CGFloat(parts[1] / 255), blue: CGFloat(parts[2] / 255), alpha: 1)
    }
}
