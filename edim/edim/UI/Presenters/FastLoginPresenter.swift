// SPDX-License-Identifier: EUPL-1.2

//
//  FastLoginPresenter.swift
//  edim
//
//  Created by Matīss Mamedovs on 10/04/2025.
//

import AuthWrapperPackage
import Foundation

@MainActor
public class FastLoginPresenter: BaseViewPresenter {
    
    fileprivate var loginView: FastLoginView?
    
    public func attachView(view: FastLoginView) {
        self.loginView = view
    }
    
    public func login() {
        Task {
            do {
                if let success = try? await BiometricsManager.shared.evaluatePolicyWithPasscode() {
                    await self.flowInjector?.openContent(params: "", masterView: self.loginView)
                } else {
                    self.loginView?.showLoginButton()
                }
            }
        }
    }
}
