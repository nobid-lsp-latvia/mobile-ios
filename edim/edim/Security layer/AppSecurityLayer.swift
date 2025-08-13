// SPDX-License-Identifier: EUPL-1.2

//
//  AppSecurityLayer.swift
//  edim
//
//  Created by Matīss Mamedovs on 03/12/2024.
//

import Foundation
@preconcurrency import DeviceCheck
import CommonCrypto
import Crypto
import CryptoKit
import KeychainWrapperPackage

final public class AppSecurityLayer: Sendable {
    fileprivate let ENCLAVE_KEY_ID: String = "ENCLAVE_KEY_ID"

    public static let shared = AppSecurityLayer()
    
    let service = DCAppAttestService.shared

    public func isSupported() -> Bool {
        return service.isSupported
    }
    
    public func initWalletAttestation(nonce: String, completionHandler: @escaping (String?, String?, String) -> Void, errorHandler: @escaping (Error?) -> Void) {
        service.generateKey(completionHandler: { keyID, error in
            // save key in keychain
            guard let keyID = keyID else {
                print("Error generating key: \(error?.localizedDescription ?? "")")
                errorHandler(error)
                return
            }
            
            self.insertKey(keyID: keyID, completion: { success in
                if success {
                    if let nonceData = nonce.data(using: .utf8) {
                        let clientDataHash = Data(SHA256.hash(data: nonceData))
                        self.service.attestKey(keyID, clientDataHash: clientDataHash, completionHandler: { data, error in
                            if let data = data?.base64URLEncodedString() {
                                completionHandler(data, keyID, nonce)
                            } else {
                                print("Error attestating key: \(error?.localizedDescription ?? "")")
                                errorHandler(error)
                                return
                            }
                        })
                    }
                }
            })
        })
    }
    
    public func createAttestation() {
        // Get nonce from BE
        
    }
}

extension AppSecurityLayer {
    fileprivate func insertKey(keyID: String, completion: @escaping (Bool) -> Void) {
        if let keyData = KeychainManager.shared.convertToData(item: keyID) {
            let query = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrAccount as String: self.ENCLAVE_KEY_ID,
                kSecValueData as String: keyData,
            ] as CFDictionary
            
            KeychainManager.shared.addItemToKeychain(query: query, completion: completion)
        }
    }
    
    fileprivate func getKeyID(completion: @escaping (String?) -> Void) {
        let query = [
            kSecClass as String: kSecClass,
            kSecAttrAccount as String: self.ENCLAVE_KEY_ID,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ] as CFDictionary
        
        KeychainManager.shared.retrieve(query: query, completion: { data in
            if let data = data, let dataString = KeychainManager.shared.convertToString(item: data) {
                completion(dataString)
                return
            }
            
            completion(nil)
        })
    }
    
    fileprivate func deleteKeyID(completion: @escaping (Bool) -> Void) {
        let query = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrAccount as String: self.ENCLAVE_KEY_ID,
            kSecAttrSynchronizable: kSecAttrSynchronizableAny
        ] as CFDictionary
        
        KeychainManager.shared.delete(query: query, completion: completion)
    }
}
