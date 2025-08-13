//
//  File.swift
//  edim
//
//  Created by Matīss Mamedovs on 11/06/2025.
//

public struct PickFilesLocalResponseObject: Codable, Sendable {
    var files: [PickFileLocalObject]
}

public struct PickFileLocalObject: Codable, Sendable {
    var path: String
    var name: String
    var size: Int
    var type: String
    var isContainer: Bool
    var isValid: Bool
    var containerInfo: ContainerInfoLocalObject?
}
