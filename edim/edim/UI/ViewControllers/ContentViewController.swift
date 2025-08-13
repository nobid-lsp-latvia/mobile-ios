// SPDX-License-Identifier: EUPL-1.2

//
//  ContentViewController.swift
//  edim
//
//  Created by Matīss Mamedovs on 01/11/2024.
//

import UIKit
import UIWrapperPackage
import SnapKit
import EudiWalletKit
import AuthWrapperPackage
import UtilitiesPackage
import WebKit


class ContentViewController: BaseViewController, ContentView {
    
    fileprivate let walletInstance: WalletInstance = WalletInstance.shared
    var wrapperView: WrapperView?
    
    fileprivate var tempPasscode: String = ""
    fileprivate var params: String = ""

    public init(params: String) {
        
        super.init(nibName: nil, bundle: nil)
        self.params = params
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }
    
    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        self.navigationController?.setNavigationBarHidden(true, animated: true)
    }

    public override func setColors() {
        self.view.backgroundColor = Colors.BACKGROUND_COLOR
        wrapperView?.backgroundColor = Colors.BACKGROUND_COLOR
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
         
        self.setColors()
        self.addUI()
        
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(self.handleDeeplink),
                                               name: NSNotification.Name(SessionData.DEEPLINK_NOTIFICATION_NAME),
                                               object: nil)
    }
    
    public func navigateToBiometry(passcode: String) {
        self.tempPasscode = passcode
        if let webView = wrapperView?.getWebView() {
            CommunicationHelper.shared.navigate(webView: webView, pathName: "activation", params: "step: '2'")
        }
    }
    
    @objc public func handleDeeplink() {
        if let filePath = SessionData.shared.getDeeplinkFilePath(), let webView = self.wrapperView?.getWebView() {
            let params: String = "filePath: '\(filePath)' , type: 'null'"
            CommunicationHelper.shared.navigate(webView: webView, pathName: "sign", params: params)
        }
        
    }
}

extension ContentViewController {
    fileprivate func addUI() {
        let route: String
        let hasMainPid: Bool = UserDefaultsManager.shared.get(key: OnboardingDestination.MAIN_PID_ISSUED) ?? false
        if let val = SessionData.shared.getDeeplinkFilePath() {
            route = "sign/\(val)/null"
        } else {
            route = hasMainPid ? "dashboard" : "activation"
        }

        wrapperView = WrapperView(resourcePath: "index", interfaces: DestinationInterface.allCases.map({ $0.rawValue }), route: route, params: self.params, color: Colors.BACKGROUND_COLOR)
        wrapperView?.backgroundColor = Colors.BACKGROUND_COLOR
        wrapperView?.delegate = self
        if let wrapperView = wrapperView {
            self.view.addSubview(wrapperView)
            
            wrapperView.snp.makeConstraints { make in
                make.top.left.right.bottom.equalToSuperview()
            }
        }
    }
}

@MainActor
extension ContentViewController: WrapperMessageProtocol {
    nonisolated public func messageReceived(interface: String, body: NSDictionary, from webView: WKWebView) {
        guard let id = body["id"] as? String else { return }
        
        guard let funcName = body["function"] as? String else { return }
        print("ID is \(id) for function \(funcName) and interface: \(interface)")
        let data = body["data"] as? [String: any Sendable]
        guard let funcObject = WebViewFunctionObject(rawValue: funcName) else { return }
        
        Task {
            if let interface = DestinationInterface(lx: interface) {
                let localInit = LocalInitObject(id: id, funcName: funcObject, params: data)
                await interface.getDestination().setLocal(parent: self, masterProtocol: self, item: localInit, for: webView)
                await (interface.getDestination() as? SettingsDestionation)?.savePasscode(passcode: self.tempPasscode)
                await interface.getDestination().start()
            }
        }
    }
}

@MainActor
public protocol ContentView: MasterViewProtocol {}
