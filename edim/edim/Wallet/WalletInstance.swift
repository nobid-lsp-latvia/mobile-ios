// SPDX-License-Identifier: EUPL-1.2

//
//  WalletInstance.swift
//  edim
//
//  Created by Matīss Mamedovs on 15/11/2024.
//


import Foundation
import EudiWalletKit
import MdocSecurity18013
import MdocDataTransfer18013
import MdocDataModel18013
import OpenID4VCI
import WalletStorage
import UIKit
import UtilitiesPackage

@MainActor
final public class WalletInstance: Sendable {
    
    fileprivate var wallet: EudiWallet?
    fileprivate var remoteSession: PresentationSession?
    
    @MainActor public static let shared = WalletInstance()
    
    public func setUp() {
        guard let walletKit = try? EudiWallet(serviceName: "test") else {
            fatalError("Unable to Initialize WalletKit")
        }
        
        wallet = walletKit
        wallet?.userAuthenticationRequired = WalletPropertyReader.shared.getAuthRequired()
        wallet?.uiCulture = UserDefaultsManager.shared.get(key: AppDestination.LANGUAGE_CODE) ?? "lv"
        wallet?.openID4VciIssuerUrl = WalletPropertyReader.shared.getIssuerUrl()
        wallet?.openID4VciConfig = .init(client: Client(public:  WalletPropertyReader.shared.getClientID()), authFlowRedirectionURI: URL(string: WalletPropertyReader.shared.getRedirectURI())!)
        wallet?.trustedReaderCertificates = getCerts()
    }
    
    public func setUiCulture(_ culture: String) {
        self.wallet?.uiCulture = culture
    }
    
    public func issueDocument(type: DocumentTypeIdentifier) async -> Bool {
        let state = await self.issue(identifier: type.rawValue)
        
        switch state {
        case .success(let id):
            print("Document issued: \(id)")
            return true
        case .dynamicIssuance:
            return false
        case .deferredSuccess:
            return false
        case .failure(let error):
            return false
        }
    }
    
    public func fetchDocuments() -> [DocumentUIModel]? {
        // In future, fetch deferred documents too
        guard let documents = self.wallet?.storage.docModels else {
            return nil
        }
        
        guard !documents.isEmpty else {
            return nil
        }
        
        var tempDocs = documents.transformToDocumentUi()
        let signatures = RealmManager.shared.getSignatures()
        for sign in signatures ?? [] {
            let docUI = SignatureHelper.shared.constructAsDocument(item: sign)
            tempDocs.append(docUI)
        }
        return tempDocs
    }
    
    public func fetchDocument(id: String) -> DocClaimsDecodable? {
        return wallet?.storage.getDocumentModel(id: id)
    }
    
    public func fetchDocument(identifier: String) {
        if let doc = self.wallet?.storage.getDocumentModel(id: identifier) {
            print("Document bearer name is: \(String(describing: doc.getBearersName()))")
        }
    }
    
    public func loadDocuments() async -> [WalletStorage.Document] {
        let docs = try? await wallet?.loadAllDocuments()
        return docs ?? []
    }
    
    public func deleteDocument(identifier: String, type: DocumentTypeIdentifier) async -> DocumentDetailsDeletionPartialState {
        
        let successState: DocumentDetailsDeletionPartialState
        
        do {
            var shouldDeleteAll: Bool {
                if type == .PID {
                    let documentPids = self.fetchIssuedDocuments(type: type)
                    let mainPid = fetchMainPidDocument()
                    
                    guard documentPids.count > 1 else {
                        return true
                    }
                    return mainPid?.id == identifier
                    
                } else {
                    return false
                }
            }
            
            if shouldDeleteAll {
                UserDefaultsManager.shared.set(value: false, key: OnboardingDestination.MAIN_PID_ISSUED)
                try await wallet?.deleteAllDocuments()
                successState = .success(shouldReboot: true)
            } else {
                try await wallet?.deleteDocument(id: identifier, status: .issued)
                successState = .success(shouldReboot: false)
            }
            
        } catch {
            return .failure(error)
        }
        
        return successState
    }
    
    public func deleteAllDocuments() async -> Bool {
        do {
            try await wallet?.deleteAllDocuments()
            UserDefaultsManager.shared.set(value: false, key: OnboardingDestination.MAIN_PID_ISSUED)
            return true
        } catch {
            return false
        }
    }
    
    public func fetchIssuedDocuments(type: DocumentTypeIdentifier) -> [DocClaimsDecodable] {
        return wallet?.storage.docModels.filter({ $0.docType ==  type.rawValue}) ?? []
    }
    
    public func fetchMainPidDocument() -> DocClaimsDecodable? {
        return fetchIssuedDocuments(type: .PID).sorted { $0.createdAt > $1.createdAt }.last
    }
    
    public func hasMainPid() -> Bool {
        return self.fetchMainPidDocument() != nil
    }
    
    public func getScopedDocuments() async throws -> [ScopedDocument] {
        if let metadata = try await wallet?.getIssuerMetadata() {
            return metadata.credentialsSupported.compactMap { credential in
                switch credential.value {
                case .msoMdoc(let config):
                    return ScopedDocument(
                        name: config.display.first?.name ?? "",
                        issuer: metadata.display.first?.name ?? "",
                        configId: credential.key.value,
                        isPid: DocumentTypeIdentifier(rawValue: config.docType) == .PID
                    )
                    // MARK: - TODO Re-activate isPid Check once SD-JWT PID Rule book is in place in ARF.
                case .sdJwtVc(let config):
                    //        guard let vct = config.vct else {
                    //          return nil
                    //        }
                    return ScopedDocument(
                        name: config.display.first?.name ?? "",
                        issuer: metadata.display.first?.name ?? "",
                        configId: credential.key.value,
                        //isPid: DocumentTypeIdentifier(rawValue: vct) == .sdJwtPid
                        isPid: false
                    )
                default: return nil
                }
            }
        } else {
            return []
        }
    }
    
    public func qrcodeIssue(uri: String) async -> OfferedIssuanceModel? {
        do {
            let model = try await wallet?.resolveOfferUrlDocTypes(uriOffer: uri)
            return model
        } catch {
            return nil
        }
    }
    
    public func issueDocumentOffer(uri: String, models: [OfferedDocModel], txCode: String?) async -> Bool {
        do {
            let doc = try await wallet?.issueDocumentsByOfferUrl(offerUri: uri, docTypes: models, txCodeValue: txCode)
            
            let id = doc?.first?.id ?? ""
            
            RealmManager.shared.insertTransaction(id: id, type: .DOCUMENT_ISSUED)
            RealmManager.shared.insertFavoriteDocument(documentID: id)
            return true
        } catch {
            print(error)
            return false
        }
    }
    
    public func startRemotePresentation(uri: String) async -> (PresentationSession?, UserRequestInfo?) {
        let data = uri.data(using: .utf8) ?? Data()
        let session = await wallet?.beginPresentation(flow: .openid4vp(qrCode: data))
        self.remoteSession = session
        print(session?.disclosedDocuments)
        let item = await session?.receiveRequest()
        print(item)
        return (session, item)
    }
    
    public func generateResponse(items: RequestItems, onCancel: (@Sendable () -> Void)? = nil, onSuccess: (@Sendable (URL?) -> Void)? = nil) async  {
        print(items)
        await self.remoteSession?.sendResponse(userAccepted: true, itemsToSend: items, onCancel: onCancel, onSuccess: onSuccess)
    }
    
    public func valueForElementIdentifier(
        with documentId: String,
        elementIdentifier: String,
        isMandatory: Bool,
        parser: (String) -> String
    ) -> DocValue {
        
        guard let document = fetchDocument(id: documentId) else {
            return .unavailable("")
        }
        
        let claims = document.docClaims
            .parseDates(
                parser: {
                    Locale.current.localizedDateTime(
                        date: $0,
                        uiFormatter: "dd MMM yyyy"
                    )
                }
            )
            .parseUserPseudonym()
        
        guard let element = claims.first(where: { $0.name == elementIdentifier }) else {
            return .unavailable("")
        }
        
        if let image = element.dataValue.image {
            if isMandatory {
                return .mandatory(.image(image))
            } else {
                return .image(image)
            }
        }
        
        var stringValue: String {
            if let nested = element.children {
                return element.flattenNested(nested: nested).stringValue
            } else {
                return element.stringValue
            }
        }
        
        if isMandatory {
            return .mandatory(.string(stringValue))
        } else {
            return .string(stringValue)
        }
    }
    
    public func addSignAndSealType() -> [ScopedDocument] {
        let doc1 = ScopedDocument(name: SignatureHelper.ESIGN_NAME,
                                  issuer: "",
                                  configId: SignatureHelper.ESIGN_TYPE,
                                  isPid: false)
        let doc2 = ScopedDocument(name: SignatureHelper.ESEAL_NAME,
                                  issuer: "",
                                  configId: SignatureHelper.ESEAL_TYPE,
                                  isPid: false)
        
        return [doc1, doc2]
    }
    
    let IBAN_NAME: String = "IBAN"
    let IBAN_TYPE: String = "eu.europa.ec.eudi.iban"
    
    public func addPaymentType() -> [ScopedDocument] {
        let doc = ScopedDocument(name: IBAN_NAME, issuer: "", configId: IBAN_TYPE, isPid: false)
        
        return [doc]
    }
}

extension WalletInstance {
    fileprivate func issue(identifier: String) async -> IssueDocumentPartialState {
        do {
            
            if let issuedDocument = try await wallet?.issueDocument(docType: nil, scope: nil, identifier: identifier) {
                if issuedDocument.isDeferred {
                    return .deferredSuccess
                } else if let authorizePresentationUrl = issuedDocument.authorizePresentationUrl {
                    guard let presentationUrl = authorizePresentationUrl.toCompatibleUrl(),
                          let presentationComponents = URLComponents(url: presentationUrl, resolvingAgainstBaseURL: true) else {
                        return .failure(WalletCoreError.unableToIssueAndStore)
                    }
                    
                    return .dynamicIssuance
                } else {
                    return .success(issuedDocument.id)
                }
            } else {
                return .failure(WalletCoreError.unableToIssueAndStore)
            }
        } catch {
            print(error)
            return .failure(WalletCoreError.unableToIssueAndStore)
        }
    }
}

extension WalletInstance {
    fileprivate func getCerts() -> [Data] {
        guard let cert = Data(name: "eudi_pid_issuer_ut", ext: "der") else {
            return []
        }
        return [cert]
    }
}

public enum DocValue {
    case string(String)
    case unavailable(String)
    case mandatory(MandatoryValue)
    case image(UIImage)
    
    public var string: String? {
        switch self {
        case .string(let string):
            return string
        case .unavailable(let string):
            return string
        case .mandatory(let value):
            if case .string(let string) = value {
                return string
            }
            return nil
        default:
            return nil
        }
    }
    
    public var image: UIImage? {
        switch self {
        case .image(let image):
            return image
        case .mandatory(let value):
            if case .image(let image) = value {
                return image
            }
            return nil
        default:
            return nil
        }
    }
}

extension DocValue {
    public enum MandatoryValue {
        case string(String)
        case image(UIImage)
    }
}
