// SPDX-License-Identifier: EUPL-1.2

//
//  TransactionDestination.swift
//  edim
//
//  Created by Matīss Mamedovs on 20/02/2025.
//


final class TransactionDestination: Destination, Sendable {
        
    public static let shared = TransactionDestination()
    
    public override init() {
        super.init()
    }
        
    override func start() {
        Task {
            guard let localInit = await self.local else {
                return
            }
            
            switch localInit.funcName {
            case .getTransactions:
                await self.getTransactions(localInit: localInit)
            default:
                break
            }
        }
    }
}

extension TransactionDestination {
    fileprivate func getTransactions(localInit: LocalInitObject) async {
        let transactions = RealmManager.shared.getTransactions(for: localInit.params?["documentId"] as? String)

        let docDict = ["transactions": transactions ?? []]
        if let local = self.local {
            Task {
                await self.inject(id: local.id, status: .SUCCESS, message: nil, data: docDict)
            }
        }
    }
}
