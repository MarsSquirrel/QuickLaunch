//
//  SettingsView.swift
//  QuickLaunch
//
//  Created by MarsSquirrel on 7/4/26.
//

import SwiftUI
import AppKit

struct ProjectsSettingsView: View {
    @State private var projectsDirectoryURL: URL?
    @State private var preferredEditorAppPath: String?
    @State private var robloxUserId: String = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Text("Settings")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Button("Choose Projects Directory") {
                chooseProjectsDirectory()
            }

            if let projectsDirectoryURL = projectsDirectoryURL {
                Text("Current Projects Directory:")
                    .font(.headline)
                Text(projectsDirectoryURL.path)
                    .font(.subheadline)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: 400)
            }

            Divider()

            Button("Choose Editor to Open Projects") {
                choosePreferredEditorApp()
            }

            if let preferredEditorAppPath = preferredEditorAppPath {
                Text("Current Preferred Editor:")
                    .font(.headline)
                Text(preferredEditorAppPath)
                    .font(.subheadline)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: 400)
            }
            
            Divider()

            Text("Roblox User ID")
                .font(.headline)

            TextField("Enter your Roblox User ID", text: $robloxUserId)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 300)
                .onChange(of: robloxUserId) { _, newValue in
                    let filtered = newValue.filter { $0.isNumber }
                    if filtered != newValue {
                        robloxUserId = filtered
                    }
                    UserDefaults.standard.set(filtered, forKey: "RobloxUserId")
                }

            Divider()

            Button("Close Settings") {
                dismiss()
            }
            .keyboardShortcut("q", modifiers: .command)

            Spacer()
        }
        .padding()
        .frame(minWidth: 500, minHeight: 300)
        .onAppear {
            loadStoredPreferences()
        }
    }

    private func chooseProjectsDirectory() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.title = "Choose Projects Directory"
        panel.prompt = "Select"

        if panel.runModal() == .OK, let url = panel.url {
            do {
                let bookmarkData = try url.bookmarkData(
                    options: [.withSecurityScope],
                    includingResourceValuesForKeys: nil,
                    relativeTo: nil
                )
                UserDefaults.standard.set(bookmarkData, forKey: "ProjectsDirectoryBookmark")
                self.projectsDirectoryURL = url
                
                NotificationCenter.default.post(name: Notification.Name("refreshProjects"), object: nil)
            } catch {
                print("Failed to create bookmark data for Projects Directory: \(error)")
            }
        }
    }

    private func choosePreferredEditorApp() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.title = "Choose Application to Open Projects"
        panel.prompt = "Select"

        if panel.runModal() == .OK, let url = panel.url {
            UserDefaults.standard.set(url.path, forKey: "PreferredEditorAppPath")
            self.preferredEditorAppPath = url.path
        }
    }

    private func loadStoredPreferences() {
        if let bookmarkData = UserDefaults.standard.data(forKey: "ProjectsDirectoryBookmark") {
            var isStale = false
            do {
                let url = try URL(
                    resolvingBookmarkData: bookmarkData,
                    options: [.withSecurityScope],
                    relativeTo: nil,
                    bookmarkDataIsStale: &isStale
                )
                
                // Must access security scope even just to display/read structural properties
                let accessGranted = url.startAccessingSecurityScopedResource()
                
                if isStale {
                    // Try to update the bookmark silently instead of wiping it out
                    if let newBookmark = try? url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil) {
                        UserDefaults.standard.set(newBookmark, forKey: "ProjectsDirectoryBookmark")
                    }
                }
                
                self.projectsDirectoryURL = url
                
                if accessGranted {
                    url.stopAccessingSecurityScopedResource()
                }
                
            } catch {
                print("Failed to resolve bookmark: \(error)")
                UserDefaults.standard.removeObject(forKey: "ProjectsDirectoryBookmark")
            }
        }

        if let path = UserDefaults.standard.string(forKey: "PreferredEditorAppPath") {
            preferredEditorAppPath = path
        }
        
        robloxUserId = UserDefaults.standard.string(forKey: "RobloxUserId") ?? ""
    }
}
