// SPDX-License-Identifier: EUPL-1.2

//
//  MetaHelper.swift
//  edim
//
//  Created by Matīss Mamedovs on 05/02/2025.
//

import Foundation
import EudiWalletKit
import MdocSecurity18013
import MdocDataTransfer18013
import MdocDataModel18013
import OpenID4VCI
import WalletStorage
import UIKit

@MainActor
final public class MetaHelper: Sendable {
    @MainActor public static let shared = MetaHelper()
    
    func constructMeta(item: DocClaimsDecodable) -> Meta {
        let uiDoc = item.transformToDocumentUi()
        let detailDoc = item.transformToDocumentDetailsUi()
        
        let meta = Meta(id: uiDoc.value.id,
                        type: detailDoc.documentName,
                        issuanceState: uiDoc.value.state.rawValue.uppercased(),
                        hasExpired: uiDoc.value.hasExpired,
                        expirationDate: item.getExpiryDate(type: detailDoc.type),
                        issuingAuthority: item.getIssuanceAuthority(type: detailDoc.type),
                        issuingCountry: item.getIssuingCountry(type: detailDoc.type),
                        issuanceDate: item.getIssuanceDate(type: detailDoc.type),
                        displayNumber: item.getDisplayNumber(type: detailDoc.type),
                        description: item.getDescription(type: detailDoc.type),
                        additionalInfo: item.getAdditionalInfo(type: detailDoc.type),
                        isFavorite: RealmManager.shared.isFavoriteDocument(documentID: uiDoc.value.id)
            )
        
        return meta
    }
    
    func constructMeta(signature: DocumentUIModel) -> Meta {
        let isESign: Bool = signature.value.title == SignatureHelper.ESIGN_NAME ? true : false
        
        let realmSignature = RealmManager.shared.getSignature(Sid: signature.value.id)
        
        let meta = Meta(id: signature.value.id,
                        type: isESign ? SignatureHelper.ESIGN_NAME : SignatureHelper.ESEAL_NAME,
                        issuanceState: signature.value.state.rawValue.uppercased(),
                        hasExpired: signature.value.hasExpired,
                        expirationDate: realmSignature?.expiresOn ?? "",
                        issuingAuthority: "",
                        issuingCountry: "",
                        issuanceDate: realmSignature?.issuedOn ?? "",
                        displayNumber: "",
                        description: realmSignature?.cn ?? "",
                        additionalInfo: "",
                        isFavorite: RealmManager.shared.isFavoriteDocument(documentID: signature.value.id)
            )
        
        return meta
    }
}
