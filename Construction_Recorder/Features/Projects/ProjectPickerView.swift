import SwiftUI

struct ProjectPickerView: View {
    var projects: [Project]
    var onSelect: (Project) -> Void

    var body: some View {
        VStack(spacing: 0) {
            AppHeader(title: "Projects", subtitle: "Select the job before you capture")

            ScrollView {
                VStack(spacing: ObliSpacing.md) {
                    ForEach(projects) { project in
                        Button {
                            onSelect(project)
                        } label: {
                            ObliCard(accent: ObliColors.amber) {
                                VStack(alignment: .leading, spacing: ObliSpacing.md) {
                                    HStack(alignment: .top) {
                                        VStack(alignment: .leading, spacing: 5) {
                                            Text(project.name)
                                                .font(ObliTypography.title())
                                                .foregroundStyle(ObliColors.slate950)

                                            Text(project.code)
                                                .font(ObliTypography.mono(12, weight: .semibold))
                                                .foregroundStyle(ObliColors.slate600)
                                        }

                                        Spacer()

                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(ObliColors.slate400)
                                    }

                                    Text(project.address)
                                        .font(ObliTypography.body(14))
                                        .foregroundStyle(ObliColors.slate600)

                                    HStack {
                                        ObliTag(title: project.role, systemImage: "person.text.rectangle")
                                        ObliTag(title: project.phase, systemImage: "square.grid.3x3")
                                    }
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(ObliSpacing.lg)
            }
        }
    }
}

#Preview {
    ProjectPickerView(projects: [
        Project(name: "Mercer Tower", code: "MER-L2", address: "120 Mercer Street", role: "Superintendent", phase: "Level 2 structure", defaultRFIManager: "Nora Kim")
    ]) { _ in }
}
