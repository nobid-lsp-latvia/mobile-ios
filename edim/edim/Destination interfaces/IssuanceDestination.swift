// SPDX-License-Identifier: EUPL-1.2

//
//  IssuanceDestination.swift
//  edim
//
//  Created by Matīss Mamedovs on 28/01/2025.
//
import QRCodeScannerPackage
import Foundation
import MdocDataTransfer18013
import MdocDataModel18013
import EudiWalletKit
import UtilitiesPackage
import UIKit

final class IssuanceDestination: Destination, Sendable {
    
    public static let shared = IssuanceDestination()
    
    @MainActor fileprivate var offerIssuanceModel: OfferedIssuanceModel?
    @MainActor fileprivate var offerUri: String = ""
    public var tempRemotePresentation: RemotePresentationLocalResponse?
    
    var isSignAction: Bool = true
    @MainActor var eSeals: [ElectronicSignatureItem] = []
    
    fileprivate var paymentTimer: Timer?
    fileprivate var paymentTimerCounter: Int = 0
    fileprivate var paymentPingUrl: String = ""
    fileprivate var paymentCompleteUrl: String = ""
    fileprivate var creditor: String = ""
    
    public override init() {
        super.init()
    }
    
    override func start() {
        Task {
            guard let localInit = await self.local else {
                return
            }
            
            switch localInit.funcName {
            case .getDocumentOptions:
                await self.getDocumentOptions(localInit: localInit)
            case .issueDocument:
                await self.issue(localInit: localInit)
            case .scanQrCode:
                await self.scanQrCode(localInit: localInit)
            case .resolveDocumentOffer:
                await self.resolveDocumentOffer(localInit: localInit)
            case .getOfferCodeData:
                await self.getOfferCodeData(localInit: localInit)
            case .issueDocumentOffer:
                await self.issueDocumentOffer(localInit: localInit)
            case .getPidDetails:
                await self.getPidDetails(localInit: localInit)
            case .getUserSignatureOptions:
                await self.getUserSignatureOptions(localInit: localInit)
            case .selectUserSignatures:
                await self.selectUserSignatures(localInit: localInit)
            case .launchSEB:
                await self.launchSEB(localInit: localInit)
                // PRESENTATION
            case .getRequestDocuments:
                await self.getRequestDocuments(localInit: localInit)
            case .confirmRequest:
                await self.confirmRequest(localInit: localInit)
            default:
                break
            }
        }
    }
    
    private let PID_TYPE_CONSTANT: String = "eu.europa.ec.eudi.pid_mdoc"
    private let MDL_TYPE_CONSTANT: String = "eu.europa.ec.eudi.mdl_mdoc"
    private let DIPLOMA_TYPE_CONSTANT: String = "eu.europa.ec.eudi.rtu_diploma_mdoc"
}

extension IssuanceDestination {
    fileprivate func issue(localInit: LocalInitObject) async {
        if let type = localInit.params?["documentType"] as? String {
            if let local = self.local {
                Task {
                    await self.inject(id: local.id, status: .SUCCESS, message: nil, data: nil as String?)
                }
            }
            
            var offerType = ""
            if type == self.PID_TYPE_CONSTANT {
                offerType = "pid"
            } else if type == self.MDL_TYPE_CONSTANT {
                offerType = "mdl"
            } else if type == self.DIPLOMA_TYPE_CONSTANT {
                offerType = "rtu"
            }
            
            if offerType.isEmpty {
                if type == SignatureHelper.ESIGN_TYPE {
                    isSignAction = true
                } else {
                    isSignAction = false
                }
                WalletService.shared.getRedirectUrlForLVRTC(completionCallback: { redirectUrl in
                    
                    let vc = LVRTCAuthViewController(redirectUrl: redirectUrl)
                    vc.delegate = self
                    self.parent?.present(vc, animated: true)
                })
            } else {
                WalletService.shared.getOfferUri(type: offerType, completionCallback: { uri in
                    Task {
                        let models = await WalletInstance.shared.qrcodeIssue(uri: uri.urlData)
                        let success = await WalletInstance.shared.issueDocumentOffer(uri: uri.urlData, models: models?.docModels ?? [], txCode: nil)
                        
                        if success {
                            UserDefaultsManager.shared.set(value: true, key: OnboardingDestination.MAIN_PID_ISSUED)
                            self.navigate(pathName: "documentOfferManual", params: "status: 'success'")
                        } else {
                            self.navigate(pathName: "documentOfferManual", params: "status: 'error'")
                        }
                    }
                }, eparakstsErrorCallback: {
                    Task {
                        let vc = EparakstsViewController()
                        vc.delegate = self
                        self.parent?.present(vc, animated: true)
                    }
                }, errorCallback: {
                    Task {
                        self.navigate(pathName: "documentOfferManual", params: "status: 'error'")
                    }
                })
            }
        }
    }
    
    fileprivate func getDocumentOptions(localInit: LocalInitObject) async {
        do {
            var returnItems: [[String: String]] = []
            var types = try await WalletInstance.shared.getScopedDocuments().filter( { !$0.configId.contains("jwt") })
            types.append(contentsOf: WalletInstance.shared.addSignAndSealType())
            let docs = await WalletInstance.shared.fetchDocuments() ?? []
            if docs.isEmpty {
                let type = types.first(where: { $0.isPid })
                var item: [String: String] = [:]
                item["text"] = type?.name
                item["type"] = type?.configId
                item["exists"] = "false"
                returnItems.append(item)
            } else {
                for type in types {
                    var item: [String: String] = [:]
                    
                    item["text"] = type.name
                    item["type"] = type.configId
                    if type.configId == "eu.europa.ec.eudi.eseal" {
                        item["exists"] = "false"
                    } else {
                        item["exists"] = !docs.contains(where: { $0.value.title == type.name }) ? "false" : "true"
                    }
                    
                    returnItems.append(item)
                }
            }
            
            let docDict = ["options": returnItems]
            if let local = self.local {
                Task {
                    await self.inject(id: local.id, status: .SUCCESS, message: nil, data: docDict)
                }
            }
            
        } catch {
            print(error)
        }
    }
    
    fileprivate func scanQrCode(localInit: LocalInitObject) async {
        if let parent = self.parent {
            QRScannerManager.shared.setUp()
            QRScannerManager.shared.delegate = self
            QRScannerManager.shared.runSession(for: parent)
            
            if let local = self.local {
                Task {
                    await self.inject(id: local.id, status: .SUCCESS, message: nil, data: nil as String?)
                }
            }
        }
    }
    
    fileprivate func resolveDocumentOffer(localInit: LocalInitObject) async {
        if let model = self.offerIssuanceModel {
            var isPid: Bool = false
            var docs: [[String: String]] = []
            for doc in model.docModels {
                if doc.displayName == "PID" {
                    isPid = true
                }
                let item: [String: String] = ["title": doc.displayName]
                docs.append(item)
            }
            
            let respObj = ResolveOfferLocalResponseObject(documents: docs, issuerName: model.issuerName, txCodeLength: model.txCodeSpec?.length)
            
            if let local = self.local {
                Task {
                    if isPid {
                        await self.inject(id: local.id, status: .SUCCESS, message: nil, data: respObj)
                    } else {
                        if WalletInstance.shared.hasMainPid() {
                            await self.inject(id: local.id, status: .SUCCESS, message: nil, data: respObj)
                        } else {
                            await self.inject(id: local.id, status: .ERROR, message: nil, data: nil as String?)
                        }
                    }
                    
                }
            }
        } else {
            if let local = self.local {
                Task {
                    await self.inject(id: local.id, status: .ERROR, message: nil, data: nil as String?)
                }
            }
        }
    }
    
    fileprivate func getOfferCodeData(localInit: LocalInitObject) async {
        if let model = self.offerIssuanceModel {
            let respObj = OfferCodeLocalResponseObject(offerUri: self.offerUri, issuerName: model.issuerName, txCodeLength: model.txCodeSpec?.length ?? 0)
            
            if let local = self.local {
                Task {
                    await self.inject(id: local.id, status: .SUCCESS, message: nil, data: respObj)
                }
            }
        } else {
            if let local = self.local {
                Task {
                    await self.inject(id: local.id, status: .ERROR, message: nil, data: nil as String?)
                }
            }
        }
    }
    
    fileprivate func issueDocumentOffer(localInit: LocalInitObject) async {
        if let model = self.offerIssuanceModel, let uri = localInit.params?["offerUri"] as? String {
            let res = await WalletInstance.shared.issueDocumentOffer(uri: uri, models: model.docModels, txCode: localInit.params?["txCode"] as? String)
            if let local = self.local {
                Task {
                    if res {
                        UserDefaultsManager.shared.set(value: true, key: OnboardingDestination.MAIN_PID_ISSUED)
                        await self.inject(id: local.id, status: .SUCCESS, message: nil, data: res)
                    } else {
                        await self.inject(id: local.id, status: .ERROR, message: nil, data: nil as String?, error: Texts.WRONG_CONFIRMATION_CODE)
                    }
                }
            }
        }
    }
    
    fileprivate func getPidDetails(localInit: LocalInitObject) async {
        let name = WalletInstance.shared.fetchMainPidDocument()?.transformToDocumentDetailsUi().holdersName ?? ""
        if let local = self.local {
            Task {
                await self.inject(id: local.id, status: .SUCCESS, message: nil, data: ["firstName": name])
            }
        }
    }
    
    fileprivate func getUserSignatureOptions(localInit: LocalInitObject) async {
        var seals: [[String: String]] = []
        
        for seal in self.eSeals {
            var item: [String: String] = [:]
            item["id"] = seal.Sid
            item["name"] = seal.cn
            item[Signature.codingKey(for: \.expiresOn) ?? ""] = seal.expiresOn
            item[Signature.codingKey(for: \.issuedOn) ?? ""] = seal.issuedOn
            item["type"] = SignatureHelper.ESEAL_NAME
            
            seals.append(item)
        }
        
        var eSeals = ["eSeal": seals]
        
        if let local = self.local {
            Task {
                await self.inject(id: local.id, status: .SUCCESS, message: nil, data: ["options": eSeals])
            }
        }
    }
    
    fileprivate func selectUserSignatures(localInit: LocalInitObject) async {
        if let ids = localInit.params?["selectedIds"] as? [String] {
            for id in ids {
                for sign in self.eSeals {
                    if id == sign.Sid {
                        if !RealmManager.shared.signatureExists(Sid: sign.Sid) {
                            RealmManager.shared.insertElectronicSignature(signature: sign, isSign: false)
                            RealmManager.shared.insertTransaction(id: sign.Sid, type: .DOCUMENT_ISSUED)
                            RealmManager.shared.insertFavoriteDocument(documentID: sign.Sid)
                        }
                    }
                }
            }
        }
        
        if let local = self.local {
            Task {
                await self.inject(id: local.id, status: .SUCCESS, message: nil, data: nil as String?)
            }
        }
        self.navigate(pathName: "documentOfferManual", params: "status: 'success'")
    }
    
    fileprivate func launchSEB(localInit: LocalInitObject) async {
        if let url = URL(string: "seb-lv://") {
            if UIApplication.shared.canOpenURL(url) {
                await UIApplication.shared.open(url, options: [:])
                
                if let local = self.local {
                    Task {
                        await self.inject(id: local.id, status: .SUCCESS, message: nil, data: nil as String?)
                    }
                }
            } else {
                if let url = URL(string: "https://apps.apple.com/lv/app/seb-latvia/id531306865") {
                    if UIApplication.shared.canOpenURL(url) {
                        await UIApplication.shared.open(url, options: [:])
                        if let local = self.local {
                            Task {
                                await self.inject(id: local.id, status: .SUCCESS, message: nil, data: nil as String?)
                            }
                        }
                    } else {
                        if let local = self.local {
                            Task {
                                await self.inject(id: local.id, status: .ERROR, message: nil, data: nil as String?)
                            }
                        }
                    }
                }
            }
        }
    }
    
    fileprivate func issueFromQr(result: String) {
        Task { @MainActor in
            if result.isEmpty {
                self.navigate(pathName: "documentOfferManual", params: "status: 'error'")
            } else {
                let model = await WalletInstance.shared.qrcodeIssue(uri: result)
                self.offerUri = result
                self.offerIssuanceModel = model
                
                self.navigate(pathName: "documentOffer")
            }
        }
    }
    
    fileprivate func startRemotePresentation(result: String) async {
        let result = await WalletInstance.shared.startRemotePresentation(uri: result)
        if let session = result.0, let item = result.1 {
            
            var verifierName: String = item.readerCertificateIssuer ?? ""
            let verifierIsTrusted: Bool = item.readerAuthValidated ?? false
            var presentationTransactionData: PresentationTransactionData?
            var docs: [RemotePresentationDocument] = []
            
            for document in session.disclosedDocuments {
                var fields: [RemotePresentationField] = []
                if document.isMsoMdoc {
                    for field in document.msoMdoc?.nameSpacedElements.first?.elements ?? [] {
                        var value = WalletInstance.shared.valueForElementIdentifier(with: document.docId, elementIdentifier: field.elementIdentifier, isMandatory: !field.isOptional, parser: {
                            Locale.current.localizedDateTime(
                                date: $0,
                                uiFormatter: "dd MMM yyyy"
                            )
                        })
                        if field.elementIdentifier == "driving_privileges" {
                            guard let doc1 = WalletInstance.shared.fetchDocument(id: document.docId) else { return }
                            guard let claim = doc1.docClaims.first(where: { $0.name == "driving_privileges" } ) else { return }
                            var privileges: String = ""
                            
                            for children in claim.children ?? [] {
                                for child in children.children ?? [] {
                                    if child.name == "vehicle_category_code" {
                                        privileges += child.stringValue + ", "
                                    }
                                }
                            }
                            privileges = String(privileges.dropLast())
                            privileges = String(privileges.dropLast())
                            value = .string(privileges)
                        }
                        let fld = RemotePresentationField(id: field.elementIdentifier + document.docId, readableName: field.displayName, value: value.string ?? "Not available", checked: field.isSelected, enabled: field.isSelected, elementIdentifier: field.elementIdentifier, isRequired: field.intentToRetain)
                        fields.append(fld)
                    }
                } else if document.isSdJwt {
                    for field in document.sdJwt?.sdJwtElements ?? [] {
                        print(field)
                        let elementIdentifier: String = field.elementPath.first ?? ""
                        let value = WalletInstance.shared.valueForElementIdentifier(with: document.docId, elementIdentifier: elementIdentifier, isMandatory: !field.isOptional, parser: {
                            Locale.current.localizedDateTime(
                                date: $0,
                                uiFormatter: "dd MMM yyyy"
                            )
                        })
                        
                        let fld = RemotePresentationField(id: elementIdentifier + document.docId, readableName: (field.displayNames.first ?? elementIdentifier) ?? "", value: value.string ?? "Not available", checked: field.isSelected, enabled: field.isSelected, elementIdentifier: elementIdentifier, isRequired: field.intentToRetain)
                        fields.append(fld)
                    }
                    
                    do {
                        var verName = verifierName
                        
                        let offset = verName.count % 4
                        if offset != 0 {
                            for _ in 1...offset {
                                verName += "="
                            }
                        }
                        
                        
                        guard let transactionData = verName.fromBase64()?.data(using: .utf8) else {
                            return }
                        let payment = try JSONDecoder().decode(Payment.self, from: transactionData)
                        presentationTransactionData = PresentationTransactionData(paymentId: payment.paymentId, amount: String(payment.instructedAmount), currency: payment.currency, creditor: payment.creditor, purpose: payment.purpose)
                        self.creditor = payment.creditor
                    } catch {
                        print(error)
                    }                    
                }

                
                if let doc = WalletInstance.shared.fetchDocument(id: document.docId) {
                    let meta = MetaHelper.shared.constructMeta(item: doc)
                    var masterDoc = RemotePresentationDocument(title: document.msoMdoc?.displayName ?? "", meta: meta, fields: fields)
                    docs.append(masterDoc)
                }
            }
            
            let respObj = RemotePresentationLocalResponse(verifierName: verifierName, verifierIsTrusted: verifierIsTrusted, transactionData: presentationTransactionData, documents: docs)
            
            self.tempRemotePresentation = respObj
            self.navigate(pathName: "documentPresentation")
        } else {
            self.navigate(pathName: "documentOfferManual", params: "status: 'presentationError'")
        }
    }
    
    fileprivate func isPresentationAction(url: String) -> Bool {
        for value in OpenIDPresentationScheme.allCases {
            if url.starts(with: value.rawValue) {
                return true
            }
        }
        
        return false
    }
    
    fileprivate func isIssuanceAction(url: String) -> Bool {
        for value in CredentialOfferIssuanceScheme.allCases {
            if url.starts(with: value.rawValue) {
                return true
            }
        }
        
        return false
    }
}

extension IssuanceDestination: QRCodeActionDelegate {
    nonisolated func showError(_ error: QRCodeScannerPackage.ScanningError) {
        print(error)
    }
    
    nonisolated func showQRCodeResult(result: String) {
        Task { @MainActor in
            if self.isPresentationAction(url: result) {
                await self.startRemotePresentation(result: result)
            } else if self.isIssuanceAction(url: result) {
                self.issueFromQr(result: result)
            }
        }
    }
}

// PRESENTATION
extension IssuanceDestination {
    fileprivate func getRequestDocuments(localInit: LocalInitObject) async {
        if let resp = self.tempRemotePresentation {
            if let local = self.local {
                Task {
                    await self.inject(id: local.id, status: .SUCCESS, message: nil, data: resp)
                }
            }
        }
    }
    
    fileprivate func confirmRequest(localInit: LocalInitObject) async {
        if let fields = localInit.params?["fields"] as? [String: Bool], let remoteItem = self.tempRemotePresentation {
            var requestItems: RequestItems = [:]
            
            for item in remoteItem.documents {
                let docID = item.meta.id
                
                var typeSt: String = ""
                switch item.meta.type {
                case "PID":
                    typeSt = DocumentTypeIdentifier.PID.rawValue
                case "mDL":
                    // without .mdl
                    typeSt = "org.iso.18013.5.1"
                case "Diploma":
                    typeSt = DocumentTypeIdentifier.Diploma.rawValue
                default:
                    typeSt = item.meta.type
                }
                let type: NameSpace = typeSt
                var identifiers: [RequestItem] = []
                
                for field in item.fields {
                    if fields.contains(where: { $0.key == field.id && $0.value == true }) {
                        let requestItem = RequestItem(elementIdentifier: field.elementIdentifier)
                        identifiers.append(requestItem)
                    }
                }
                
                var secondLevelResp: [NameSpace: [RequestItem]] = [type: identifiers]
                requestItems[docID] = secondLevelResp
            }
            
            await WalletInstance.shared.generateResponse(items: requestItems, onCancel: {
                Task {
                    if let local = await self.local {
                        await self.inject(id: local.id, status: .ERROR, message: nil, data: nil as String?)
                    }
                }
            }, onSuccess: { url in
                Task {
                    if await self.isPaymentUrl(url: url?.absoluteString ?? "") {
                        await self.navigate(pathName: "paymentDone", params: "step: 'loading'")
                        await self.setPaymentPingUrl(url: (url?.absoluteString ?? ""))
                        
                        DispatchQueue.main.async {
                            self.paymentTimer = Timer.scheduledTimer(timeInterval: 1.0, target: self, selector: #selector(self.ping), userInfo: nil, repeats: true)
                        }
                    } else {
                        await RealmManager.shared.insertTransaction(id: remoteItem.documents.first?.meta.id ?? "", type: .DOCUMENT_PRESENTED, authority: self.tempRemotePresentation?.verifierName ?? "")
                        if let local = await self.local {
                            if let url = url {
                                await self.inject(id: local.id, status: .SUCCESS, message: nil, data: ["redirectUrl": url])
                            } else {
                                await self.inject(id: local.id, status: .SUCCESS, message: nil, data: nil as String?)
                            }
                            
                        }
                    }
                }
            })
        }
    }
    
    @MainActor func setPaymentPingUrl(url: String) {
        self.paymentCompleteUrl = url
        self.paymentPingUrl = url.replacingOccurrences(of: "/complete/", with: "/status/")
    }
    
    @objc fileprivate func ping() {
        print("PING PAYMENT STATUS")
        self.paymentTimerCounter += 1
        if self.paymentTimerCounter == 30 {
            self.removeTimer()
            self.emitPaymentStatus(status: "CANC")
            RealmManager.shared.insertTransaction(id: self.tempRemotePresentation?.documents.first?.meta.id ?? "", type: .DOCUMENT_PAYMENT, status: .ERROR, authority: self.creditor)
        } else {
            PaymentService.shared.pingPaymentStatus(requestUrl: self.paymentPingUrl, completionCallback: { status in
                self.emitPaymentStatus(status: status)
                if status == "ACSC" {
                    // transaction
                    self.removeTimer()
                    self.openPaymentRedirect()
                    RealmManager.shared.insertTransaction(id: self.tempRemotePresentation?.documents.first?.meta.id ?? "", type: .DOCUMENT_PAYMENT, status: .SUCCESS, authority: self.creditor)
                    // success
                } else if ["NAUT", "RJCT", "CANC"].contains(status) {
                    // transaction
                    self.removeTimer()
                    self.openPaymentRedirect()
                    RealmManager.shared.insertTransaction(id: self.tempRemotePresentation?.documents.first?.meta.id ?? "", type: .DOCUMENT_PAYMENT, status: .ERROR, authority: self.creditor)

                    // failed
                }
                // else continue
            }, errorCallback: {
                self.removeTimer()
                self.emitPaymentStatus(status: "CANC")
                RealmManager.shared.insertTransaction(id: self.tempRemotePresentation?.documents.first?.meta.id ?? "", type: .DOCUMENT_PAYMENT, status: .ERROR, authority: self.creditor)
            })
        }
    }
    
    fileprivate func removeTimer() {
        self.paymentTimerCounter = 0
        self.paymentPingUrl = ""
        self.paymentTimer?.invalidate()
        self.paymentTimer = nil
    }
    
    fileprivate func isPaymentUrl(url: String) -> Bool {
        return url.lowercased().contains("a2pay")
    }
    
    fileprivate func openPaymentRedirect() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0, execute: {
            if let url = URL(string: self.paymentCompleteUrl) {
                if UIApplication.shared.canOpenURL(url) {
                    UIApplication.shared.open(url, options: [:])
                }
            }
        })
    }
}

extension IssuanceDestination: EparakstsAuthFinishedDelegate {
    nonisolated func eparakstsAuthFinished(isSuccess: Bool) {
        if isSuccess {
            Task {
                if let local = await self.local {
                    await self.issue(localInit: local)
                }
            }
        } else {
            Task {
                await self.navigate(pathName: "documentOfferManual", params: "status: 'error'")
            }
        }
    }
}

@MainActor extension IssuanceDestination: IdentitiesResultDelegate {
    nonisolated func signResult(success: Bool) {
        Task {
            await self.navigate(pathName: "documentOfferManual", params: "status: 'error'")
        }
    }
    
    nonisolated func identitiesResult(result: String) {
        Task {
            if !result.isEmpty {
                await WalletService.shared.getLVRTCIdentities(token: result, completionCallback: { res in
                    Task {
                        if let res = res {
                            if await self.isSignAction {
                                for sign in res.eSign {
                                    if await !RealmManager.shared.signatureExists(Sid: sign.Sid) {
                                        await RealmManager.shared.insertElectronicSignature(signature: sign, isSign: true)
                                        await RealmManager.shared.insertTransaction(id: sign.Sid, type: .DOCUMENT_ISSUED)
                                        await RealmManager.shared.insertFavoriteDocument(documentID: sign.Sid)
                                    }
                                }
                                
                                if let local = await self.local {
                                    await self.inject(id: local.id, status: .SUCCESS, message: nil, data: nil as String?)
                                }
                                await self.navigate(pathName: "documentOfferManual", params: "status: 'success'")
                            } else {
                                if res.eSeal.count > 1 {
                                    Task { @MainActor in
                                        self.eSeals = res.eSeal
                                        if let local = self.local {
                                            await self.inject(id: local.id, status: .SUCCESS, message: nil, data: nil as String?)
                                        }
                                        self.navigate(pathName: "signatureSelect")
                                    }
                                } else if res.eSeal.count == 0 {
                                    if let local = await self.local {
                                        await self.navigate(pathName: "documentOfferManual", params: "status: 'error'", query: "error: 'sign_not_found_signing_identity'")
                                    }
                                } else {
                                    for sign in res.eSeal {
                                        if await !RealmManager.shared.signatureExists(Sid: sign.Sid) {
                                            await RealmManager.shared.insertElectronicSignature(signature: sign, isSign: false)
                                            await RealmManager.shared.insertTransaction(id: sign.Sid, type: .DOCUMENT_ISSUED)
                                            await RealmManager.shared.insertFavoriteDocument(documentID: sign.Sid)
                                        }
                                    }
                                    
                                    if let local = await self.local {
                                        await self.inject(id: local.id, status: .SUCCESS, message: nil, data: nil as String?)
                                    }
                                    await self.navigate(pathName: "documentOfferManual", params: "status: 'success'")
                                }
                            }
                        }
                    }
                })
            } else {
                await self.navigate(pathName: "documentOfferManual", params: "status: 'error'")
            }
        }
    }
}

