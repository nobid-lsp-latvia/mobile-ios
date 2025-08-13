// SPDX-License-Identifier: EUPL-1.2

//
//  OnboardingDestination.swift
//  edim
//
//  Created by Matīss Mamedovs on 22/01/2025.
//

import Foundation
import AuthWrapperPackage
import UtilitiesPackage

final class OnboardingDestination: Destination, Sendable {
    static let MAIN_PID_ISSUED: String = "MAIN_PID_ISSUED"
    
    public static let shared = OnboardingDestination()
    
    public override init() {
        super.init()
    }
    
    override func start() {
        Task {
            guard let localInit = await self.local else {
                return
            }
            
            switch localInit.funcName {
            case .initiateEParaksts:
                await self.initiateEParaksts()
            case .submitEmail:
                await self.submitEmail()
            case .verifyEmailOTP:
                await self.verifyEmailOTP()
            case .submitSms:
                await self.submitSms()
            case .verifySmsOTP:
                await self.verifySmsOTP()
            case .initialiseWallet:
                await self.initialiseWallet()
            default:
                break
            }
        }
        
    }
}

extension OnboardingDestination {
    fileprivate func initiateEParaksts() {
        Task {
            if let local = self.local {
                let vc = EparakstsViewController()
                vc.delegate = self
                self.parent?.present(vc, animated: true)
                await self.inject(id: local.id, status: .SUCCESS, message: nil, data: nil as String?)
            }
        }
    }
    
    fileprivate func submitEmail() {
        Task {
            if let local = self.local {
                let email = local.params?["email"] as? String ?? ""
                PersonService.shared.onboardEmail(email: email, completionCallback: {
                    Task {
                        await self.inject(id: local.id, status: .SUCCESS, message: nil, data: nil as String?)
                    }
                }, errorCallback: {
                    Task {
                        await self.inject(id: local.id, status: .ERROR, message: nil, data: nil as String?)
                    }
                })
            }
        }
    }
    
    fileprivate func verifyEmailOTP() {
        Task {
            if let local = self.local {
                let code = local.params?["otp"] as? String ?? ""
                PersonService.shared.verifyEmail(code: code, completionCallback: {
                    Task {
                        await self.inject(id: local.id, status: .SUCCESS, message: nil, data: nil as String?)
                        //self.navigate(pathName: "loading")
                    }
                }, errorCallback: { error in
                    Task {
                        await self.inject(id: local.id, status: .ERROR, message: nil, data: nil as String?, error: String(error))
                    }
                })
            }
        }
    }
    
    fileprivate func submitSms() {
        Task {
            if let local = self.local {
                let phone = local.params?["number"] as? String ?? ""
                PersonService.shared.onboardPhone(phone: phone, completionCallback: {
                    Task {
                        await self.inject(id: local.id, status: .SUCCESS, message: nil, data: nil as String?)
                    }
                }, errorCallback: {
                    Task {
                        await self.inject(id: local.id, status: .ERROR, message: nil, data: nil as String?)
                    }
                })
            }
        }
    }
    
    fileprivate func verifySmsOTP() {
        Task {
            if let local = self.local {
                let code = local.params?["otp"] as? String ?? ""
                PersonService.shared.verifyPhone(code: code, completionCallback: {
                    Task {
                        await self.inject(id: local.id, status: .SUCCESS, message: nil, data: nil as String?)
                    }
                }, errorCallback: { error in
                    Task {
                        await self.inject(id: local.id, status: .ERROR, message: nil, data: nil as String?, error: String(error))
                    }
                })
            }
        }
    }
    
    fileprivate func initialiseWallet() {
        Task {
            if let local = self.local {
                WalletService.shared.getOfferUri(type: "pid", completionCallback: { uri in
                    Task {
                        UserDefaultsManager.shared.set(value: true, key: OnboardingDestination.MAIN_PID_ISSUED)
                        let models = await WalletInstance.shared.qrcodeIssue(uri: uri.urlData)
                        let result = await WalletInstance.shared.issueDocumentOffer(uri: uri.urlData, models: models?.docModels ?? [], txCode: nil)
                        
                        Task {
                            if result {
                                await self.inject(id: local.id, status: .SUCCESS, message: nil, data: nil as String?)
                            } else {
                                await self.inject(id: local.id, status: .ERROR, message: nil, data: nil as String?, error: "authentication_error")
                            }
                        }
                    }
                }, eparakstsErrorCallback: {
                    Task {
                        await self.inject(id: local.id, status: .ERROR, message: nil, data: nil as String?)
                    }
                }, errorCallback: {
                    Task {
                        await self.inject(id: local.id, status: .ERROR, message: nil, data: nil as String?)
                    }
                })
            }
        }
    }
}

extension OnboardingDestination: EparakstsAuthFinishedDelegate {
    nonisolated func eparakstsAuthFinished(isSuccess: Bool) {
        if isSuccess {
            Task {
                await PersonService.shared.getPersonData(completionCallback: { person in
                    if person == nil {
                        Task {
                            await self.navigate(pathName: "onboarding", params: "step: '1'")
                        }
                    } else {
                        Task {
                            await self.navigate(pathName: "loading")
                        }
                    }
                }, errorCallback: {})
            }
        }
    }
}
