// SPDX-License-Identifier: EUPL-1.2

//
//  EparakstsViewController.swift
//  edim
//
//  Created by Matīss Mamedovs on 10/01/2025.
//

import Foundation
import UIKit
import SnapKit
import WebKit

@MainActor
final public class EparakstsViewController: UIViewController, Sendable {
    
    var webView: WKWebView?

    var skip: Bool = true
    var once: Bool = true
    
    var authCode: String = ""
    
    public weak var delegate: EparakstsAuthFinishedDelegate?
    
    public override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        
        if authCode.isEmpty {
            self.delegate?.eparakstsAuthFinished(isSuccess: false)
        }
    }
    
    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        self.navigationController?.setNavigationBarHidden(true, animated: true)
    }
    
    public override func viewDidLoad() {
        super.viewDidLoad()
        
        self.view.backgroundColor = Colors.BACKGROUND_COLOR
        setUp()
    }
    
    fileprivate func setUp() {
        webView = WKWebView()

        webView?.navigationDelegate = self
        guard let webView else { return }
        self.view.addSubview(webView)
        webView.snp.makeConstraints { make in
            make.left.right.bottom.top.equalToSuperview()
        }
        startWebView()
    }
    
    @objc func startWebView() {
        if let url = URL(string: AppApiProvider.shared.getEparakstsAuth()) {
            webView?.load(URLRequest(url: url))
            webView?.allowsBackForwardNavigationGestures = true
        }
    }
    
    public func checkForDeeplink(url: URL) -> Bool {
        if url.absoluteString.starts(with: "eparakstsid") {
            let tempURL = url
            let items = getQueryItems(tempURL)
            let base = tempURL.absoluteStringByTrimmingQuery() ?? ""
            var params: [URLQueryItem] = []
            for item in items {
                var value: String = item.value
                if item.key == "successurl" {
                    value = "nobid.lv:///resume_authn?url=\(item.value)"
                } else if item.key == "failureurl" {
                    value = "nobid.lv:///resume_authn?url=\(item.value)"
                }
                
                let param = URLQueryItem(name: item.key, value: value)
                params.append(param)
            }
            var result = URLComponents(string: base)
            result?.queryItems = params
            
            guard let resultURL = result?.url else { return true }
            UIApplication.shared.open(resultURL, options: [:], completionHandler: nil)
            return false
        } else if url.absoluteString.starts(with: "nobid.lv") {
            let items = getQueryItems(url)
            
            if let item = items["code"] {
                self.authCode = items["code"] ?? ""
                SessionData.shared.setAuthToken(self.authCode)
                print("auth code is: " + authCode)
                self.webView?.removeFromSuperview()
                self.webView = nil
                self.delegate?.eparakstsAuthFinished(isSuccess: true)
                self.dismiss(animated: true)
                return false
            } else {
                SessionData.shared.setAuthToken("")
                self.webView?.removeFromSuperview()
                self.webView = nil
                self.delegate?.eparakstsAuthFinished(isSuccess: false)
                self.dismiss(animated: true)
                return false
            }
            
        }
        
        return true
    }
    
    func getQueryItems(_ urlString: URL) -> [String : String] {
        var queryItems: [String : String] = [:]
        let components: NSURLComponents? = getURLComonents(urlString.absoluteString)
        for item in components?.queryItems ?? [] {
            queryItems[item.name] = item.value?.removingPercentEncoding
        }
        return queryItems
    }
    
    func getURLComonents(_ urlString: String?) -> NSURLComponents? {
        var components: NSURLComponents? = nil
        let linkUrl = URL(string: urlString?.addingPercentEncoding(withAllowedCharacters: CharacterSet.urlQueryAllowed) ?? "")
        if let linkUrl = linkUrl {
            components = NSURLComponents(url: linkUrl, resolvingAgainstBaseURL: true)
        }
        return components
    }
}

extension EparakstsViewController: WKNavigationDelegate {
    public func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
        if let url = navigationAction.request.url {
            print(url.absoluteString)
            let val = self.checkForDeeplink(url: url)
            print("AAAAAAAA:\(val ? "YES" : "NO" )")
            decisionHandler(val ? .allow : .cancel)
        } else {
            print("AAAAAAAA:\("NO")")
            decisionHandler(.cancel)
        }
    }
}

public extension URL {
    func absoluteStringByTrimmingQuery() -> String? {
        if let urlcomponents = NSURLComponents(url: self, resolvingAgainstBaseURL: false) {
            urlcomponents.query = nil
            return urlcomponents.string
        }
        return nil
    }
}

public protocol EparakstsAuthFinishedDelegate: AnyObject {
    func eparakstsAuthFinished(isSuccess: Bool)
}
