// SPDX-License-Identifier: EUPL-1.2

//
//  DocumentsDestination.swift
//  edim
//
//  Created by Matīss Mamedovs on 10/12/2024.
//

import WebKit

final class DocumentsDestination: Destination, Sendable {
        
    public static let shared = DocumentsDestination()
    
    public override init() {
        super.init()
    }
        
    override func start() {
        Task {
            guard let localInit = await self.local else {
                return
            }
            
            switch localInit.funcName {
            case .getDocuments:
                await self.getDocuments()
            case .getDocumentDetails:
                await self.getDocument(localInit: localInit)
            case .deleteDocument:
                await self.delete(localInit: localInit)
            case .setDocumentFavorite:
                await self.setDocumentFavorite(localInit: localInit)
            default:
                break
            }
        }
    }
}

extension DocumentsDestination {
    fileprivate func delete(localInit: LocalInitObject) async {
        if let id = localInit.params?["documentId"] as? String {
            if let document = WalletInstance.shared.fetchDocument(id: id) {
                RealmManager.shared.insertTransaction(id: id, type: .DOCUMENT_DELETED)
                RealmManager.shared.deleteFavoriteDocument(documentID: id)
                let state: DocumentDetailsDeletionPartialState = await WalletInstance.shared.deleteDocument(identifier: id, type: document.transformToDocumentDetailsUi().type)
                switch state {
                case .success(shouldReboot: let shouldReboot):
                    let dict = ["status": shouldReboot ? "all_deleted" : "deleted" ]
                    if let local = self.local {
                        Task {
                            await self.inject(id: local.id, status: .SUCCESS, message: nil, data: dict)
                        }
                    }
                case .failure(_):
                    break
                }
            } else if RealmManager.shared.signatureExists(Sid: id) {
                RealmManager.shared.insertTransaction(id: id, type: .DOCUMENT_DELETED)
                RealmManager.shared.deleteFavoriteDocument(documentID: id)
                RealmManager.shared.deleteSignature(Sid: id)

                let dict = ["status": "deleted" ]
                if let local = self.local {
                    Task {
                        await self.inject(id: local.id, status: .SUCCESS, message: nil, data: dict)
                    }
                }
            }
        }
    }
    
    fileprivate func getDocuments() {
        let docs = WalletInstance.shared.fetchDocuments() ?? []
        
        var responseArray: [GetDocumentsLocalResponse] = []
        
        for doc in docs.enumerated() {
            if doc.element.value.heading == SignatureHelper.ESIGN_NAME || doc.element.value.heading == SignatureHelper.ESEAL_NAME {
                let meta = MetaHelper.shared.constructMeta(signature: doc.element)
                
                let resp = GetDocumentsLocalResponse(meta: meta)
                
                responseArray.append(resp)
            } else {
                if let doc1 = WalletInstance.shared.fetchDocument(id: doc.element.value.id) {
                    let meta = MetaHelper.shared.constructMeta(item: doc1)
                    
                    let resp = GetDocumentsLocalResponse(meta: meta)
                    
                    responseArray.append(resp)
                }
            }
        }
        
        let docDict = ["documents": responseArray]
        if let local = self.local {
            Task {
                await self.inject(id: local.id, status: .SUCCESS, message: nil, data: docDict)
            }
        }
    }
    
    fileprivate func getDocument(localInit: LocalInitObject) {
        if let id = localInit.params?["documentId"] as? String {
            if let document = WalletInstance.shared.fetchDocument(id: id) {
                var documentImage: String = ""

                var details: [[String: String]] = []
                for documentField in document.docClaims {
                    if let identifier = document.configurationIdentifier, identifier ==  "eu.europa.ec.eudi.iban_sd_jwt_vc", documentField.name == "status" {
                        // Dont show status claim as it's hidden by Android SDK
                        continue
                    }
                    var item: [String: String] = [:]
                    item["type"] = documentField.name == "signature_usual_mark" ? "signature" : "default"
                    item["identifier"] = documentField.name
                    item["label"] = documentField.displayName == nil ? documentField.name : documentField.displayName
                    
                    if documentField.name == "driving_privileges" {
                        var privileges: String = ""
                        for children in documentField.children ?? [] {
                            for child in children.children ?? [] {
                                if child.name == "vehicle_category_code" {
                                    privileges += child.stringValue + ", "
                                }
                            }
                        }
                        privileges = String(privileges.dropLast())
                        privileges = String(privileges.dropLast())
                        item["value"] = privileges
                    } else {
                        if documentField.name == "signature_usual_mark" {
                            item["image"] = documentField.dataValue.base64
                        } else {
                            item["value"] = documentField.stringValue
                            if documentField.name == "portrait" {
                                documentImage = documentField.dataValue.base64 ?? ""
                                item["value"] = "Shown above"
                            }
                        }
                        
                    }
                    
                    details.append(item)
                }
                let meta = MetaHelper.shared.constructMeta(item: document)
                let respObj = DocumentDetailLocalResponseObject(meta: meta, documentDetails: details, documentImage: documentImage)
                if let local = self.local {
                    Task {
                        await self.inject(id: local.id, status: .SUCCESS, message: nil, data: respObj)
                    }
                }
            } else if RealmManager.shared.signatureExists(Sid: id) {
                if let realmDocument = RealmManager.shared.getSignature(Sid: id) {
                    let document = SignatureHelper.shared.constructAsDocument(item: realmDocument)
                    var details: [[String: String]] = []
                    
                    let type: String = "default"
                    
                    var item1: [String: String] = [:]
                    item1["type"] = type
                    item1["identifier"] = Signature.codingKey(for: \.Sid)
                    item1["label"] = Signature.codingKey(for: \.Sid)
                    item1["value"] = realmDocument.Sid
 
                    var item2: [String: String] = [:]
                    item2["type"] = type
                    item2["identifier"] = Signature.codingKey(for: \.cn)
                    item2["label"] = Signature.codingKey(for: \.cn)
                    item2["value"] = realmDocument.cn
                    
                    var item3: [String: String] = [:]
                    item3["type"] = type
                    item3["identifier"] = Signature.codingKey(for: \.expiresOn)
                    item3["label"] = Signature.codingKey(for: \.expiresOn)
                    
                    item3["value"] = Locale.current.localizedDateTime(
                        date: realmDocument.expiresOn,
                        uiFormatter: "dd MMM yyyy"
                    )
                    
                    var item4: [String: String] = [:]
                    item4["type"] = type
                    item4["identifier"] = Signature.codingKey(for: \.issuedOn)
                    item4["label"] = Signature.codingKey(for: \.issuedOn)
                    item4["value"] = Locale.current.localizedDateTime(
                        date: realmDocument.issuedOn,
                        uiFormatter: "dd MMM yyyy"
                    )
                    
                    var item5: [String: String] = [:]
                    item5["type"] = type
                    item5["identifier"] = "type"
                    item5["label"] = "type"
                    item5["value"] = realmDocument.isSign ? SignatureHelper.ESIGN_NAME : SignatureHelper.ESEAL_NAME
                    
                    details.append(item1)
                    details.append(item2)
                    details.append(item3)
                    details.append(item4)
                    details.append(item5)
                    
                    let meta = MetaHelper.shared.constructMeta(signature: document)
                    let respObj = DocumentDetailLocalResponseObject(meta: meta, documentDetails: details, documentImage: "")
                    if let local = self.local {
                        Task {
                            await self.inject(id: local.id, status: .SUCCESS, message: nil, data: respObj)
                        }
                    }
                }
            }
        }
    }
    
    fileprivate func setDocumentFavorite(localInit: LocalInitObject) {
        if let id = localInit.params?["documentId"] as? String, let isFavorite = localInit.params?["isFavorite"] as? Bool {
            if isFavorite {
                RealmManager.shared.insertFavoriteDocument(documentID: id)
            } else {
                RealmManager.shared.deleteFavoriteDocument(documentID: id)
            }
            
            if let local = self.local {
                Task {
                    await self.inject(id: local.id, status: .SUCCESS, message: nil, data: nil as String?)
                }
            }
        }
    }
}
