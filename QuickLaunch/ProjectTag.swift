//
//  ProjectTag.swift
//  QuickLaunch
//
//  Created by MarsSquirrel on 7/4/26.
//


import Foundation

enum ProjectTag: String {
    case roblox
    case git
    case node
    case rust
    case docker
}

struct Project: Identifiable {

    let id = UUID()

    let name: String
    let path: URL
    let tags: [ProjectTag]

    let createdDate: Date
    let iconPath: URL?
    
    let placeId: Int64?
    let universeId: Int64?
}
