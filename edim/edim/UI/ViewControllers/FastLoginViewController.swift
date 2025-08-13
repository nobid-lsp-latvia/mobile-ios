// SPDX-License-Identifier: EUPL-1.2

//
//  FastLoginViewController.swift
//  edim
//
//  Created by Matīss Mamedovs on 10/04/2025.
//

import Foundation
import UIKit
import SnapKit
import AuthWrapperPackage

@MainActor
final public class FastLoginViewController: BaseViewController {
    
    fileprivate let presenter: FastLoginPresenter = FastLoginPresenter()
    
    fileprivate let logoImageView: UIImageView = UIImageView()
    fileprivate let titleLabel: UILabel = UILabel()
    fileprivate let loginButton: UIButton = UIButton()
    
    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        
        self.navigationController?.setNavigationBarHidden(true, animated: true)
        
        
    }
    
    public override func viewDidLoad() {
        super.viewDidLoad()
                
        self.presenter.attachView(view: self)
        Task {
            await WalletInstance.shared.loadDocuments()
            setUp()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: {
                self.presenter.login()
            })
        }
        
    }
    
    
    override func setColors() {
        self.view.backgroundColor = Colors.BACKGROUND_COLOR
        self.titleLabel.textColor = Colors.FAST_LOGIN_CONTENT_COLOR
        self.loginButton.backgroundColor = Colors.FAST_LOGIN_CONTENT_COLOR
        self.loginButton.setTitleColor(Colors.FAST_LOGIN_BUTTON_TEXT_COLOR, for: UIControl.State())
    }
    
    fileprivate func setUp() {
        // TO-DO
        logoImageView.contentMode = .scaleAspectFit
        logoImageView.image = UIImage(named: "ic_splash_transparent")
        self.view.addSubview(logoImageView)
        
        let width = self.view.frame.width - 30
        
        logoImageView.snp.makeConstraints { make in
            make.width.height.equalTo(width)
            make.centerY.equalToSuperview().offset(-150)
            make.centerX.equalToSuperview()
        }
        
        let name = WalletInstance.shared.fetchMainPidDocument()?.getFirstName()
        self.titleLabel.text = "Hey, " + (name ?? "") + "!"
        self.titleLabel.font = UIFont.systemFont(ofSize: 30, weight: .bold)
        self.titleLabel.textAlignment = .center
        self.titleLabel.numberOfLines = 0
        self.view.addSubview(titleLabel)
        
        titleLabel.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.top.equalTo(logoImageView.snp.bottom).offset(10)
        }
        
        self.loginButton.addTarget(self, action: #selector(loginTapped), for: .touchUpInside)
        self.loginButton.setTitle(Texts.LOGIN_TITLE, for: UIControl.State())
        self.loginButton.titleLabel?.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        self.loginButton.clipsToBounds = true
        self.loginButton.layer.cornerRadius = 12.0
        self.loginButton.isHidden = true
        self.view.addSubview(loginButton)
        
        loginButton.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.top.equalTo(titleLabel.snp.bottom).offset(40)
            make.width.equalTo(width)
            make.height.equalTo(48)
        }
    }
    
    @objc func loginTapped() {
        UIView.animate(withDuration: 0.3, animations: {
            self.loginButton.alpha = 0
        }, completion: { (value: Bool) in
            self.loginButton.isHidden = true
        })
        self.presenter.login()
    }
    
}

extension FastLoginViewController: FastLoginView {
    public func showLoginButton() {
        UIView.animate(withDuration: 0.3, animations: {
            self.loginButton.alpha = 1
        }, completion: { (value: Bool) in
            self.loginButton.isHidden = false
        })
    }
}
