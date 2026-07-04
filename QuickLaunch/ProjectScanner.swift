//
//  ProjectScanner.swift
//  QuickLaunch
//
//  Created by MarsSquirrel on 7/4/26.
//


import Foundation
import AppKit

private enum PreferencesKeys {
    static let projectsDirectoryBookmark = "ProjectsDirectoryBookmark"
}

struct RojoProjectFile: Codable {
    let servePlaceIds: [Int64]?
}

final class ProjectScanner {

    private func resolveProjectsDirectory() -> URL? {
        let defaults = UserDefaults.standard
        if let bookmarkData = defaults.data(forKey: PreferencesKeys.projectsDirectoryBookmark) {
            var isStale = false
            if let url = try? URL(resolvingBookmarkData: bookmarkData, options: [.withSecurityScope], relativeTo: nil, bookmarkDataIsStale: &isStale) {
                _ = url.startAccessingSecurityScopedResource()
                if isStale {
                    // Attempt to re-save a fresh bookmark
                    if let newData = try? url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil) {
                        defaults.set(newData, forKey: PreferencesKeys.projectsDirectoryBookmark)
                    }
                }
                return url
            }
        }
        return nil
    }

    @discardableResult
    private func promptForProjectsDirectory() -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Choose"
        panel.message = "Choose your Projects directory"
        if panel.runModal() == .OK, let url = panel.url {
            let defaults = UserDefaults.standard
            if let data = try? url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil) {
                defaults.set(data, forKey: PreferencesKeys.projectsDirectoryBookmark)
            }
            _ = url.startAccessingSecurityScopedResource()
            return url
        }
        return nil
    }
    
    private func parseQuickLaunchFile(_ url: URL) -> (Int64?, Int64?) {

        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            return (nil, nil)
        }

        var placeId: Int64?
        var universeId: Int64?

        let lines = text.split(separator: "\n")

        for line in lines {

            let parts = line.split(separator: "=")
            if parts.count != 2 { continue }

            let key = parts[0].trimmingCharacters(in: .whitespaces)
            let value = parts[1].trimmingCharacters(in: .whitespaces)

            switch key {

            case "placeId":
                placeId = Int64(value)

            case "universeId":
                universeId = Int64(value)

            default:
                break
            }
        }

        return (placeId, universeId)
    }

    func scan() -> [Project] {

        let root: URL
        if let configured = resolveProjectsDirectory() {
            root = configured
        } else if let chosen = promptForProjectsDirectory() {
            root = chosen
        } else {
            let desktopURL = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
            root = desktopURL.appendingPathComponent("Projects")
        }
        print("Scanning root: \(root.path)")

        guard let folders =
            try? FileManager.default.contentsOfDirectory(
                at: root,
                includingPropertiesForKeys: [
                    .creationDateKey,
                    .contentModificationDateKey
                ]
            )
        else {
            return []
        }

        return folders.compactMap { folder in
            let values =
                try? folder.resourceValues(
                    forKeys: [
                        .creationDateKey,
                        .contentModificationDateKey
                    ]
                )

            var tags: [ProjectTag] = []

            if FileManager.default.fileExists(
                atPath:
                    folder
                    .appendingPathComponent(
                        "default.project.json"
                    ).path
            ) {
                tags.append(.roblox)
            }

            if FileManager.default.fileExists(
                atPath:
                    folder
                    .appendingPathComponent(".git").path
            ) {
                tags.append(.git)
            }

            if FileManager.default.fileExists(
                atPath:
                    folder
                    .appendingPathComponent(
                        "package.json"
                    ).path
            ) {
                tags.append(.node)
            }

            if FileManager.default.fileExists(
                atPath:
                    folder
                    .appendingPathComponent(
                        "Cargo.toml"
                    ).path
            ) {
                tags.append(.rust)
            }
            
            if FileManager.default.fileExists(
                atPath:
                    folder
                    .appendingPathComponent(
                        "docker-compose.yml"
                    ).path
            ) {
                tags.append(.docker)
            }
            
            let iconPath = folder
                .appendingPathComponent("Icon.png")
            
            let iconURL =
                FileManager.default.fileExists(
                    atPath: iconPath.path
                )
                ? iconPath
                : nil
            
            let quickLaunchURL = folder.appendingPathComponent("quicklaunch.toml")

            var placeId: Int64? = nil
            var universeId: Int64? = nil

            if FileManager.default.fileExists(atPath: quickLaunchURL.path) {
                let parsed = parseQuickLaunchFile(quickLaunchURL)
                placeId = parsed.0
                universeId = parsed.1
            }

            return Project(
                name: folder.lastPathComponent,
                path: folder,
                tags: tags,
                createdDate:
                    values?.creationDate ?? .now,
                iconPath: iconURL,
                placeId: placeId,
                universeId: universeId
            )
        }
    }
}

