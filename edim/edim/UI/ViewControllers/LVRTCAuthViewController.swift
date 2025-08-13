// SPDX-License-Identifier: EUPL-1.2

//
//  LVRTCAuthViewController.swift
//  edim
//
//  Created by Matīss Mamedovs on 17/03/2025.
//

import Foundation
import UIKit
import SnapKit
import WebKit

@MainActor
final public class LVRTCAuthViewController: UIViewController, Sendable {
    
    var webView: WKWebView?
    
    fileprivate var redirectUrl: String = ""
    fileprivate var url: URL!
    
    weak var delegate: IdentitiesResultDelegate?
    
    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        self.navigationController?.setNavigationBarHidden(true, animated: true)
    }
    
    public init(redirectUrl: String) {
        self.redirectUrl = redirectUrl
        
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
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
            make.top.equalToSuperview().offset(100)
        }
        startWebView()
    }
    
    @objc func startWebView() {
        if let url = URL(string: self.redirectUrl) {
            self.url = url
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
        } else if url.absoluteString.contains("identitiesResult") {
            if let url1 = getQueryItems(url)["redirect_uri"] {
                let items = url1.components(separatedBy: "/")
                
                if let last = items.last {
                    self.webView?.removeFromSuperview()
                    self.webView = nil
                    self.delegate?.identitiesResult(result: String(last))
                    self.dismiss(animated: true)
                    return false
                }
            }
        } else if url.absoluteString.starts(with: "nobid.lv") {
            self.webView?.removeFromSuperview()
            self.webView = nil
            
            if url.absoluteString.contains("eseal-success") {
                self.delegate?.signResult(success: true)
            } else {
                self.delegate?.signResult(success: false)
            }
            self.dismiss(animated: true)
            return false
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

extension LVRTCAuthViewController: WKNavigationDelegate {
    public func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
        if let url = navigationAction.request.url {
            print(url.absoluteString)
            let val = self.checkForDeeplink(url: url)
            
            decisionHandler(val ? .allow : .cancel)
        } else {
            print("cancel")
            decisionHandler(.cancel)
        }
    }
}


public protocol IdentitiesResultDelegate: AnyObject {
    func identitiesResult(result: String)
    func signResult(success: Bool)
}



extension WKWebView {
    
    enum PrefKey {
        static let cookie = "cookies"
    }
    
    func writeDiskCookies(for domain: String, completion: @escaping () -> ()) {
        fetchInMemoryCookies(for: domain) { data in
            print("write data", data)
            UserDefaults.standard.setValue(data, forKey: PrefKey.cookie + domain)
            completion();
        }
    }
    
    
    func loadDiskCookies(for domain: String, completion: @escaping () -> ()) {
        if let diskCookie = UserDefaults.standard.dictionary(forKey: (PrefKey.cookie + domain)){
            fetchInMemoryCookies(for: domain) { freshCookie in
                
                let mergedCookie = diskCookie.merging(freshCookie) { (_, new) in new }
                
                for (cookieName, cookieConfig) in mergedCookie {
                    let cookie = cookieConfig as! Dictionary<String, Any>
                    
                    var expire : Any? = nil
                    
                    if let expireTime = cookie["Expires"] as? Double{
                        expire = Date(timeIntervalSinceNow: expireTime)
                    }
                    
                    let newCookie = HTTPCookie(properties: [
                        .domain: cookie["Domain"] as Any,
                        .path: cookie["Path"] as Any,
                        .name: cookie["Name"] as Any,
                        .value: cookie["Value"] as Any,
                        .secure: cookie["Secure"] as Any,
                        .expires: expire as Any
                    ])
                    
                    self.configuration.websiteDataStore.httpCookieStore.setCookie(newCookie!)
                    print("new cookie: \(newCookie)")
                }
                
                completion()
            }
            
        }
        else{
            completion()
        }
    }
    
    func fetchInMemoryCookies(for domain: String, completion: @escaping ([String: Any]) -> ()) {
        var cookieDict = [String: AnyObject]()
        WKWebsiteDataStore.default().httpCookieStore.getAllCookies { (cookies) in
            for cookie in cookies {
                if cookie.domain.contains(domain) {
                    cookieDict[cookie.name] = cookie.properties as AnyObject?
                }
            }
            completion(cookieDict)
        }
    }
}

extension WKWebView {
    
    private var httpCookieStore: WKHTTPCookieStore  { return WKWebsiteDataStore.default().httpCookieStore }
    
    func getCookies(for domain: String? = nil, completion: @escaping ([String : Any])->())  {
        var cookieDict = [String : AnyObject]()
        httpCookieStore.getAllCookies { cookies in
            for cookie in cookies {
                if let domain = domain {
                    if cookie.domain.contains(domain) {
                        cookieDict[cookie.name] = cookie.properties as AnyObject?
                    }
                } else {
                    cookieDict[cookie.name] = cookie.properties as AnyObject?
                }
            }
            completion(cookieDict)
        }
    }
}
