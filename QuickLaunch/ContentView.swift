//
//  ContentView.swift
//  QuickLaunch
//
//  Created by MarsSquirrel on 7/4/26.
//

import SwiftUI
import AppKit

enum ProjectFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case roblox = "Roblox"
    case git = "Git"
    case node = "Node"
    case rust = "Rust"
    case docker = "Docker"

    var id: String { rawValue }
}

extension Project {

    var lastOpenedDate: Date? {
        ProjectHistoryStore.shared.lastOpened(path.path)
    }
}

extension Notification.Name {
    static let refreshProjects = Notification.Name("refreshProjects")
}

struct ContentView: View {

    @State private var search = ""
    @State private var projects: [Project] = []
    @State private var showingSettings = false
    @State private var showingCreateAlert = false
    @State private var newProjectName: String = ""
    @State private var selectedFilter: ProjectFilter = .all
    @FocusState private var searchFocused: Bool

    var filteredProjects: [Project] {

        var result = projects

        // sort by last opened first
        result = result.sorted {
            let a = $0.lastOpenedDate?.timeIntervalSince1970 ?? 0
            let b = $1.lastOpenedDate?.timeIntervalSince1970 ?? 0
            return a > b
        }

        // search filter
        if !search.isEmpty {
            result = result.filter {
                $0.name.localizedCaseInsensitiveContains(search)
            }
        }

        // tag filter
        switch selectedFilter {

        case .all:
            break

        case .roblox:
            result = result.filter { $0.tags.contains(.roblox) }

        case .git:
            result = result.filter { $0.tags.contains(.git) }

        case .node:
            result = result.filter { $0.tags.contains(.node) }

        case .rust:
            result = result.filter { $0.tags.contains(.rust) }

        case .docker:
            result = result.filter { $0.tags.contains(.docker) }
        }

        return result
    }
    
    var body: some View {
        VStack {

            TextField(
                "Search Projects...",
                text: $search
            )
            .focused($searchFocused)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(ProjectFilter.allCases) { filter in
                        Button(filter.rawValue) {
                            selectedFilter = filter
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(
                            selectedFilter == filter
                            ? .accentColor
                            : .gray
                        )
                    }
                }
            }
            .frame(height: 40)

            Divider()

            ScrollView {

                LazyVStack {

                    ForEach(filteredProjects) {
                        project in

                        ProjectRow(
                            project: project
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {

                            ProjectHistoryStore.shared.markOpened(project.path.path)

                            let fileURL = URL(fileURLWithPath: project.path.path)
                            openInEditor(fileURL)

                            if let placeId = project.placeId,
                               let universeId = project.universeId,
                               let userId = UserDefaults.standard.string(forKey: "RobloxUserId") {

                                let urlString =
                                "roblox-studio:1+userId:\(userId)+task:EditPlace+placeId:\(placeId)+universeId:\(universeId)"

                                if let url = URL(string: urlString) {
                                    NSWorkspace.shared.open(url)
                                }
                            }
                        }
                    }
                }
            }

            Divider()
            HStack {
                Button("Create Project") {
                    showingCreateAlert = true
                }
                Spacer()
                Button("Settings") {
                    showingSettings = true
                }
            }
            .padding(.top, 8)
            .sheet(isPresented: $showingSettings) {
                ProjectsSettingsView()
            }
            .alert("Create Project", isPresented: $showingCreateAlert) {
                TextField("Project Name", text: $newProjectName)
                Button("Create") {
                    createProject(named: newProjectName)
                    newProjectName = ""
                }
                Button("Cancel", role: .cancel) {
                    newProjectName = ""
                }
            } message: {
                Text("Enter a name for the new project folder")
            }
        }
        .padding()
        .frame(
            width: 700,
            height: 500
        )
        .onAppear {
            reloadProjects()

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                searchFocused = true
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .refreshProjects)) { _ in
            reloadProjects()
        }
    }

    private func reloadProjects() {
        projects = ProjectScanner().scan()
    }
    
    private func fallbackProjectsRoot() -> URL {
        let desktop = FileManager.default
            .urls(for: .desktopDirectory, in: .userDomainMask)
            .first ?? FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Desktop")

        let projects = desktop.appendingPathComponent("Projects")

        if !FileManager.default.fileExists(atPath: projects.path) {
            try? FileManager.default.createDirectory(
                at: projects,
                withIntermediateDirectories: true
            )
        }

        return projects
    }
    
    private func openInEditor(_ url: URL) {

        let defaults = UserDefaults.standard

        var appURL = URL(fileURLWithPath: "/Applications/Visual Studio Code.app")

        if let appPath = defaults.string(forKey: "PreferredEditorAppPath"),
           !appPath.isEmpty {
            appURL = URL(fileURLWithPath: appPath)
        }

        let config = NSWorkspace.OpenConfiguration()

        NSWorkspace.shared.open(
            [url],
            withApplicationAt: appURL,
            configuration: config
        )
    }

    private func createProject(named name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        var rootURL: URL? = nil
        var securityToken: Bool = false

        if let bookmarkData = UserDefaults.standard.data(forKey: "ProjectsDirectoryBookmark") {
            var isStale = false
            do {
                let url = try URL(
                    resolvingBookmarkData: bookmarkData,
                    options: [.withSecurityScope],
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )
                
                securityToken = url.startAccessingSecurityScopedResource()
                if securityToken {
                    rootURL = url
                }
            } catch {
                print("Failed to resolve bookmark:", error)
            }
        }

        if rootURL == nil {
            rootURL = fallbackProjectsRoot()
        }

        guard let finalRootURL = rootURL else { return }
        let folderURL = finalRootURL.appendingPathComponent(trimmed)

        do {
            try FileManager.default.createDirectory(
                at: folderURL,
                withIntermediateDirectories: true,
                attributes: nil
            )

            reloadProjects()
            openInEditor(folderURL)

        } catch {
            print("Folder creation failed closely tracked here:", error)
        }

        if securityToken {
            finalRootURL.stopAccessingSecurityScopedResource()
        }
    }
}
