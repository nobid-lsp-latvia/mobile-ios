// SPDX-License-Identifier: EUPL-1.2

//
//  CommunicationHelper.swift
//  edim
//
//  Created by Matīss Mamedovs on 31/01/2025.
//

import UIKit
import Foundation
import WebKit

final public class CommunicationHelper {
    
    @MainActor static let shared = CommunicationHelper()
    
    @MainActor public func navigate(webView: WKWebView, pathName: String, params: String = "", query: String = "") {
        let str: String
        if params.isEmpty {
            str = """
                window.dispatchEvent(
                    new CustomEvent('lx-navigation', {
                      detail: {
                        path: '\(pathName)',
                      },
                    })
                  );
                """
        } else if query.isEmpty {
            str = """
                window.dispatchEvent(
                    new CustomEvent('lx-navigation', {
                      detail: {
                        path: '\(pathName)',
                        params: { \(params) },
                      },
                    })
                  );
                """
        } else {
            str = """
                window.dispatchEvent(
                    new CustomEvent('lx-navigation', {
                      detail: {
                        path: '\(pathName)',
                        params: { \(params) },
                        query: { \(query) },
                      },
                    })
                  );
                """
        }
        webView.evaluateJavaScript(str)
    }
    
    @MainActor public func emitPaymentStatus(webView: WKWebView, status: String) {
        let str: String = """
                window.dispatchEvent(
                    new CustomEvent('lx-payment-status', {
                      detail: {
                        status: '\(status)',
                      },
                    })
                  );
                """
        webView.evaluateJavaScript(str)
    }
}
