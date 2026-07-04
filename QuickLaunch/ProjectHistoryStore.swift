//
//  ProjectHistoryStore.swift
//  QuickLaunch
//
//  Created by MarsSquirrel on 7/4/26.
//


import Foundation

final class ProjectHistoryStore {

    static let shared = ProjectHistoryStore()

    private let fileURL: URL

    private var cache: [String: TimeInterval] = [:]

    init() {

        let appSupport = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first!

        let folder = appSupport
            .appendingPathComponent("QuickLaunch")

        try? FileManager.default.createDirectory(
            at: folder,
            withIntermediateDirectories: true
        )

        fileURL = folder.appendingPathComponent("history.json")

        load()
    }

    private func load() {
        guard
            let data = try? Data(contentsOf: fileURL),
            let decoded = try? JSONDecoder().decode([String: TimeInterval].self, from: data)
        else { return }

        cache = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(cache) else { return }
        try? data.write(to: fileURL)
    }

    func markOpened(_ path: String) {
        cache[path] = Date().timeIntervalSince1970
        save()
    }

    func lastOpened(_ path: String) -> Date? {
        guard let ts = cache[path] else { return nil }
        return Date(timeIntervalSince1970: ts)
    }
}
