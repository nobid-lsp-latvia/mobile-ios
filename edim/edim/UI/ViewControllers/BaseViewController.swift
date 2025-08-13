// SPDX-License-Identifier: EUPL-1.2

//
//  BaseViewController.swift
//  edim
//
//  Created by Matīss Mamedovs on 12/03/2025.
//

import Foundation
import UIKit

public class BaseViewController: UIViewController, Sendable {
    
    public override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        
        self.setColors()
    }
    
    public override func viewDidLoad() {
        super.viewDidLoad()
        if #available(iOS 17.0, *) {
            registerForTraitChanges([UITraitUserInterfaceStyle.self], handler: { (self: Self, previousTraitCollection: UITraitCollection) in
                self.setColors()
            })
        }
    }
    
    func setColors() {}
}
