// SPDX-License-Identifier: EUPL-1.2

//
//  Meta.swift
//  edim
//
//  Created by Matīss Mamedovs on 03/02/2025.
//

public struct Meta: Codable, Sendable {
    public var id: String
    public var type: String
    public var issuanceState: String
    public var hasExpired: Bool
    public var expirationDate: String
    public var issuingAuthority: String
    public var issuingCountry: String
    public var issuanceDate: String
    public var displayNumber: String
    public var description: String
    public var additionalInfo: String
    public var isFavorite: Bool
}
