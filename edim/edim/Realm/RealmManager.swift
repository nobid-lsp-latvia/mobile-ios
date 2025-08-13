// SPDX-License-Identifier: EUPL-1.2

//
//  RealmManager.swift
//  edim
//
//  Created by Matīss Mamedovs on 20/02/2025.
//

import RealmSwift
import Foundation

final public class RealmManager: Sendable {
    
    public enum TransactionState: String, CaseIterable {
        case SUCCESS, ERROR
    }
    
    @MainActor public static let shared = RealmManager()
    
    @MainActor public func insertTransaction(id: String, type: TransactionStatus, status: TransactionState = .SUCCESS, authority: String = "") {
        let item = self.constructTransaction(id: id, type: type, status: status, authority: authority)
        let realm = try? Realm()
        do {
            try realm?.write {
                realm?.add(item)
                print("transaction added succesfully")
            }
        } catch {
            print("An error occurred while saving the status: \(error)")
        }
    }
    
    public func deleteTransactions() {
        let realm = try? Realm()
        
        if let items = realm?.objects(Transaction.self) {
            do {
                try realm?.write {
                    realm?.delete(items)
                    print("transactions delete succesfully")
                }
            } catch {
                print("An error occurred while saving the status: \(error)")
            }
        }
    }
    
    public func getTransactions(for identifier: String?) -> [Transaction]? {
        let realm = try? Realm()
        if let identifier = identifier {
            let items = realm?.objects(Transaction.self).where {
                $0.documentId == identifier
            }.sorted(by: { $0.timestamp > $1.timestamp })
            
            return items?.map{$0}
        } else {
            return realm?.objects(Transaction.self).sorted(by: { $0.timestamp > $1.timestamp }).map(\.self)
        }
    }
    
    @MainActor fileprivate func constructTransaction(id: String, type: TransactionStatus, status: TransactionState, authority: String) -> Transaction {
        if let detailDoc = WalletInstance.shared.fetchDocument(id: id)?.transformToDocumentDetailsUi() {
            return Transaction(id: UUID().uuidString,
                               documentId: id,
                               docType: detailDoc.type.rawValue,
                               nameSpace: detailDoc.documentName,
                               timestamp: Int(Date().timeIntervalSince1970 * 1000),
                               status: status.rawValue,
                               authority: authority.isEmpty ? detailDoc.getIssuanceAuthority() : authority,
                               eventType: type.rawValue)
        } else if let signature = RealmManager.shared.getSignature(Sid: id) {
            return Transaction(id: UUID().uuidString,
                               documentId: id,
                               docType: signature.isSign ? SignatureHelper.ESIGN_TYPE : SignatureHelper.ESEAL_TYPE,
                               nameSpace: signature.isSign ? SignatureHelper.ESIGN_NAME : SignatureHelper.ESEAL_NAME,
                               timestamp: Int(Date().timeIntervalSince1970 * 1000),
                               status: status.rawValue,
                               authority: "",
                               eventType: type.rawValue)
        } else if id == "eparaksts" {
            return Transaction(id: UUID().uuidString,
                               documentId: id,
                               docType: SignatureHelper.ESIGN_TYPE,
                               nameSpace: SignatureHelper.ESIGN_NAME,
                               timestamp: Int(Date().timeIntervalSince1970 * 1000),
                               status: status.rawValue,
                               authority: "",
                               eventType: type.rawValue)
        } else {
            return Transaction(id: UUID().uuidString, documentId: id, docType: "", nameSpace: "", timestamp: Int(Date().timeIntervalSince1970 * 1000), status: "ERROR", authority: "", eventType: type.rawValue)
        }
    }
    
    @MainActor public func insertFavoriteDocument(documentID: String) {
        let item = self.constructFavoriteDocument(id: UUID().uuidString, documentID: documentID)
        let realm = try? Realm()
        do {
            try realm?.write {
                realm?.add(item)
                print("favorite document added succesfully")
            }
        } catch {
            print("An error occurred while saving the status: \(error)")
        }
    }
    
    @MainActor public func deleteFavoriteDocument(documentID: String) {
        let realm = try? Realm()
        
        let item = realm?.objects(FavoriteDocument.self).where {
            $0.documentID == documentID
        }.first
        
        guard let item = item else { return }
        
        do {
            try realm?.write {
                realm?.delete(item)
                print("favorite document deleted succesfully")
            }
        } catch {
            print("An error occurred while saving the status: \(error)")
        }
    }
    
    @MainActor public func isFavoriteDocument(documentID: String) -> Bool {
        let realm = try? Realm()
        let item = realm?.objects(FavoriteDocument.self).where {
            $0.documentID == documentID
        }.first
        
        return item != nil
    }
    
    @MainActor fileprivate func constructFavoriteDocument(id: String, documentID: String) -> FavoriteDocument {
        let doc = FavoriteDocument(id: id, documentId: documentID)
        
        return doc
    }
    
    @MainActor fileprivate func constructSignature(signature: ElectronicSignatureItem, isSign: Bool) -> Signature {
        let item = Signature(Sid: signature.Sid, cn: signature.cn, expiresOn: signature.expiresOn, issuedOn: signature.issuedOn, isSign: isSign)
        
        return item
    }
    
    @MainActor public func insertElectronicSignature(signature: ElectronicSignatureItem, isSign: Bool) {
        let item = self.constructSignature(signature: signature, isSign: isSign)
        let realm = try? Realm()
        do {
            try realm?.write {
                realm?.add(item)
                print("electronic signature added succesfully")
            }
        } catch {
            print("An error occurred while saving the status: \(error)")
        }
    }
    
    public func getSignatures() -> [Signature]? {
        let realm = try? Realm()
        let items = realm?.objects(Signature.self)
        
        return items?.map{$0}
    }
    
    @MainActor public func hasESign() -> Bool {
        let realm = try? Realm()
        
        let item = realm?.objects(Signature.self).where {
            $0.isSign
        }.first
        
        return item != nil
    }
    
    @MainActor public func deleteSignature(Sid: String) {
        let realm = try? Realm()
        
        let item = realm?.objects(Signature.self).where {
            $0.Sid == Sid
        }.first
        
        guard let item = item else { return }
        
        do {
            try realm?.write {
                realm?.delete(item)
                print("signature deleted succesfully")
            }
        } catch {
            print("An error occurred while saving the status: \(error)")
        }
    }
    
    public func deleteSignatures() {
        let realm = try? Realm()
        
        if let items = realm?.objects(Signature.self) {
            do {
                try realm?.write {
                    realm?.delete(items)
                    print("signatures delete succesfully")
                }
            } catch {
                print("An error occurred while saving the status: \(error)")
            }
        }
    }
    
    @MainActor public func signatureExists(Sid: String) -> Bool {
        let realm = try? Realm()
        
        let item = realm?.objects(Signature.self).where {
            $0.Sid == Sid
        }.first
        
        return item != nil
    }
    
    @MainActor public func getSignature(Sid: String) -> Signature? {
        let realm = try? Realm()
        
        let item = realm?.objects(Signature.self).where {
            $0.Sid == Sid
        }.first
        
        return item
    }
    
    @MainActor public func isSign(Sid: String) -> Bool {
        if Sid == "eparaksts" {
            return true
        }
        if let signature = self.getSignature(Sid: Sid) {
            return signature.isSign
        }
        
        return false
    }
}
