//
//  ProjectRow.swift
//  QuickLaunch
//
//  Created by MarsSquirrel on 7/4/26.
//


import SwiftUI

private func tagColor(for tag: ProjectTag) -> Color {
    switch tag {
    case .roblox:
        return .red

    case .git:
        return .orange

    case .node:
        return .green

    case .rust:
        return .brown

    case .docker:
        return .cyan
    }
}

struct ProjectRow: View {
    @State private var isHovering = false
    
    let project: Project

    var body: some View {

        HStack {

            Group {

                if let iconPath = project.iconPath,
                   let image = NSImage(contentsOfFile: iconPath.path) {

                    Image(nsImage: image)
                        .resizable()
                        .scaledToFit()

                } else {

                    Image(systemName: "folder.fill")
                        .resizable()
                        .scaledToFit()
                }
            }
            .frame(width: 36, height: 36)

            VStack(
                alignment: .leading
            ) {

                if let universeId = project.universeId, let placeId = project.placeId {
                    Text("\(project.name)\(Text(" (Universe: \(universeId, format: .number.grouping(.never)), Place: \(placeId, format: .number.grouping(.never)))").foregroundColor(.primary.opacity(0.5)))")
                        .font(.headline)
                } else {
                    Text(project.name)
                        .font(.headline)
                }

                if !project.tags.isEmpty {

                    HStack(spacing: 6) {

                        ForEach(
                            project.tags,
                            id: \.rawValue
                        ) { tag in

                            Text(tag.rawValue.capitalized)
                                .font(.caption)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(
                                    tagColor(for: tag).opacity(0.2)
                                )
                                .foregroundStyle(
                                    tagColor(for: tag)
                                )
                                .cornerRadius(6)
                        }
                    }
                }
            }

            Spacer()

            VStack(
                alignment: .trailing
            ) {

                if let lastOpened = project.lastOpenedDate {

                    Text(lastOpened, style: .relative)

                }

                Text(
                    project.createdDate,
                    style: .date
                )
            }
        }
        .padding()
        .background(isHovering ? Color.black.opacity(0.08) : Color.black.opacity(0))
        .cornerRadius(8)
        .onHover { hovering in
            isHovering = hovering
        }
    }
}
