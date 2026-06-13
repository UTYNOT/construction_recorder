import SwiftUI

struct SettingsView: View {
    var user: UserAccount?
    var authState: AuthConnectionState = .signedOut
    var sessionExpiresAt: Date?
    var project: Project?
    var rfiManagers: [DirectoryPerson] = []
    var assigneePeople: [DirectoryPerson] = []
    var onReconnect: () -> Void = {}
    var onSignOut: () -> Void = {}
    var onSaveDefaults: () -> Void = {}
    var onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: ObliSpacing.md) {
                Button {
                    onBack()
                } label: {
                    Image(systemName: "chevron.left")
                        .frame(width: ObliSpacing.tapTarget, height: ObliSpacing.tapTarget)
                }
                .buttonStyle(.plain)
                .foregroundStyle(ObliColors.slate600)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Settings")
                        .font(ObliTypography.title())
                    Text("Account and integration safety")
                        .font(ObliTypography.mono(11))
                        .foregroundStyle(ObliColors.slate600)
                }

                Spacer()
            }
            .padding(ObliSpacing.lg)
            .background(ObliColors.surface)
            .overlay(alignment: .bottom) {
                Rectangle().fill(ObliColors.slate200).frame(height: 1)
            }

            ScrollView {
                VStack(spacing: ObliSpacing.lg) {
                    ObliCard {
                        VStack(alignment: .leading, spacing: ObliSpacing.md) {
                            Text("Connected account")
                                .font(ObliTypography.mono(11, weight: .semibold))
                                .foregroundStyle(ObliColors.slate600)

                            Text(user?.displayName ?? "No account connected")
                                .font(ObliTypography.title())

                            Text(user?.email ?? "Connect Procore to sync RFIs.")
                                .font(ObliTypography.body(14))
                                .foregroundStyle(ObliColors.slate600)
                        }
                    }

                    ObliCard(accent: ObliColors.blueprintBlue) {
                        VStack(alignment: .leading, spacing: ObliSpacing.md) {
                            HStack {
                                Text("Procore")
                                    .font(ObliTypography.title())
                                Spacer()
                                ObliBadge(title: procoreBadge.title, tone: procoreBadge.tone)
                            }

                            Text(procoreStatusMessage)
                                .font(ObliTypography.body(14))
                                .foregroundStyle(ObliColors.slate600)
                                .lineSpacing(3)

                            if let sessionExpiresAt {
                                SettingRow(icon: "clock", title: "Session expires \(sessionExpiresAt.formatted(date: .abbreviated, time: .shortened))")
                            }

                            VStack(spacing: ObliSpacing.sm) {
                                ObliButton(
                                    title: reconnectTitle,
                                    systemImage: "arrow.triangle.2.circlepath",
                                    variant: .secondary,
                                    action: onReconnect
                                )

                                ObliButton(
                                    title: "Sign out",
                                    systemImage: "rectangle.portrait.and.arrow.right",
                                    variant: .destructive,
                                    action: onSignOut
                                )
                            }
                        }
                    }

                    if let project {
                        ProjectDefaultsCard(
                            project: project,
                            rfiManagers: rfiManagers,
                            assigneePeople: assigneePeople,
                            onSave: onSaveDefaults
                        )
                    }

                    ObliCard(accent: ObliColors.fieldGreen) {
                        VStack(alignment: .leading, spacing: ObliSpacing.md) {
                            Text("Local-first safeguards")
                                .font(ObliTypography.title())
                            SettingRow(icon: "mic", title: "Audio saved before transcription")
                            SettingRow(icon: "wifi.slash", title: "Drafts work without signal")
                            SettingRow(icon: "key", title: "Tokens do not live in SwiftData")
                        }
                    }
                }
                .padding(ObliSpacing.lg)
            }
        }
        .navigationBarBackButtonHidden(true)
    }
}

private struct SettingRow: View {
    var icon: String
    var title: String

    var body: some View {
        Label(title, systemImage: icon)
            .font(ObliTypography.body(14, weight: .medium))
            .foregroundStyle(ObliColors.slate800)
    }
}

private struct ProjectDefaultsCard: View {
    @Bindable var project: Project
    var rfiManagers: [DirectoryPerson]
    var assigneePeople: [DirectoryPerson]
    var onSave: () -> Void

    var body: some View {
        ObliCard(accent: ObliColors.amber) {
            VStack(alignment: .leading, spacing: ObliSpacing.md) {
                Text("Project defaults")
                    .font(ObliTypography.title())
                Text("Pre-fill new RFIs for \(project.name). You can still change any field on each RFI.")
                    .font(ObliTypography.body(13))
                    .foregroundStyle(ObliColors.slate600)
                    .lineSpacing(3)

                PersonPickerField(
                    label: "Default RFI manager",
                    name: project.defaultRFIManager,
                    people: rfiManagers,
                    manualName: $project.defaultRFIManager,
                    onPick: { person in
                        project.defaultRFIManager = person?.name ?? ""
                        project.defaultRFIManagerProcoreID = person?.id
                        onSave()
                    },
                    onManualChange: { project.defaultRFIManagerProcoreID = nil; onSave() }
                )

                PersonPickerField(
                    label: "Default assignee",
                    name: project.defaultAssignees,
                    people: assigneePeople,
                    manualName: $project.defaultAssignees,
                    onPick: { person in
                        project.defaultAssignees = person?.name ?? ""
                        project.defaultAssigneeProcoreIDs = person.map { [$0.id] } ?? []
                        onSave()
                    },
                    onManualChange: { project.defaultAssigneeProcoreIDs = []; onSave() }
                )

                SavedLocationsEditor(project: project, onSave: onSave)

                DefaultTextField(label: "Default responsible contractor", text: $project.defaultResponsibleContractor, onCommit: onSave)
                DefaultTextField(label: "Default spec section", text: $project.defaultSpecification, onCommit: onSave)

                VStack(alignment: .leading, spacing: 6) {
                    DefaultTextField(label: "RFI number prefix", text: $project.rfiNumberPrefix, placeholder: "e.g. RFI-", onCommit: onSave)
                    if !project.rfiNumberPrefix.isEmpty {
                        Text("New RFIs will read like \(project.rfiNumberPrefix)032 — Procore fills the number.")
                            .font(ObliTypography.body(12))
                            .foregroundStyle(ObliColors.slate400)
                    }
                }
            }
        }
    }
}

/// Hybrid field: pick from the live Procore people when available, or type when
/// there are none (offline) — so it always works and never blocks.
private struct PersonPickerField: View {
    var label: String
    var name: String
    var people: [DirectoryPerson]
    @Binding var manualName: String
    var onPick: (DirectoryPerson?) -> Void
    var onManualChange: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            DefaultCaption(label)

            if people.isEmpty {
                TextField("None", text: $manualName)
                    .textFieldStyle(.plain)
                    .font(ObliTypography.body(15))
                    .onChange(of: manualName) { onManualChange() }
                    .defaultFieldBox()
            } else {
                Menu {
                    Button("None") { onPick(nil) }
                    ForEach(people) { person in
                        Button(person.name) { onPick(person) }
                    }
                } label: {
                    HStack {
                        Text(name.isEmpty ? "Choose from Procore…" : name)
                            .font(ObliTypography.body(15))
                            .foregroundStyle(name.isEmpty ? ObliColors.slate400 : ObliColors.slate950)
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ObliColors.slate400)
                    }
                    .defaultFieldBox()
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct SavedLocationsEditor: View {
    @Bindable var project: Project
    var onSave: () -> Void
    @State private var newLocation = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            DefaultCaption("Saved locations")

            if !project.savedLocations.isEmpty {
                FlowChips(items: project.savedLocations, selected: project.defaultLocation) { location in
                    project.defaultLocation = (project.defaultLocation == location) ? "" : location
                    onSave()
                } onRemove: { location in
                    project.savedLocations.removeAll { $0 == location }
                    if project.defaultLocation == location { project.defaultLocation = "" }
                    onSave()
                }
            }

            HStack(spacing: ObliSpacing.sm) {
                TextField("Add a location (e.g. Level 2, Grid C4)", text: $newLocation)
                    .textFieldStyle(.plain)
                    .font(ObliTypography.body(15))
                    .defaultFieldBox()
                Button {
                    let trimmed = newLocation.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty, !project.savedLocations.contains(trimmed) else { return }
                    project.savedLocations.append(trimmed)
                    if project.defaultLocation.isEmpty { project.defaultLocation = trimmed }
                    newLocation = ""
                    onSave()
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(ObliColors.amber)
                }
                .buttonStyle(.plain)
            }

            if !project.savedLocations.isEmpty {
                Text("Tap a location to set it as the default; tap × to remove.")
                    .font(ObliTypography.body(11))
                    .foregroundStyle(ObliColors.slate600)
            }
        }
    }
}

private struct FlowChips: View {
    var items: [String]
    var selected: String
    var onTap: (String) -> Void
    var onRemove: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: ObliSpacing.sm) {
            ForEach(items, id: \.self) { item in
                HStack(spacing: 6) {
                    Button { onTap(item) } label: {
                        HStack(spacing: 5) {
                            if item == selected {
                                Image(systemName: "star.fill").font(.system(size: 10)).foregroundStyle(ObliColors.amber)
                            }
                            Text(item).font(ObliTypography.body(14, weight: item == selected ? .semibold : .regular))
                        }
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(ObliColors.slate800)
                    Spacer()
                    Button { onRemove(item) } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(ObliColors.slate400)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, ObliSpacing.md)
                .frame(minHeight: 40)
                .background(item == selected ? ObliColors.amberLight : ObliColors.slate100)
                .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))
            }
        }
    }
}

private struct DefaultTextField: View {
    var label: String
    @Binding var text: String
    var placeholder: String = "None"
    var onCommit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            DefaultCaption(label)
            TextField(placeholder, text: $text)
                .textFieldStyle(.plain)
                .font(ObliTypography.body(15))
                .onChange(of: text) { onCommit() }
                .defaultFieldBox()
        }
    }
}

private struct DefaultCaption: View {
    var text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text.uppercased())
            .font(ObliTypography.mono(11, weight: .semibold))
            .foregroundStyle(ObliColors.slate600)
    }
}

private extension View {
    func defaultFieldBox() -> some View {
        self
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: ObliSpacing.tapTarget)
            .padding(.horizontal, ObliSpacing.md)
            .background(ObliColors.surface)
            .overlay(
                RoundedRectangle(cornerRadius: ObliSpacing.controlRadius)
                    .stroke(ObliColors.slate200, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))
    }
}

private extension SettingsView {
    var procoreBadge: (title: String, tone: ObliBadge.Tone) {
        switch authState {
        case .connected:
            ("Connected", .green)
        case .connecting:
            ("Connecting", .yellow)
        case .expired:
            ("Expired", .yellow)
        case .failed:
            ("Login error", .red)
        case .disconnected:
            ("Disconnected", .slate)
        case .signedOut:
            ("Signed out", .slate)
        }
    }

    var procoreStatusMessage: String {
        switch authState {
        case .connected:
            "OAuth is connected. Obli sends RFIs, notes, attachments, and directory requests through the backend."
        case .connecting:
            "Procore sign-in is in progress."
        case .expired:
            "The saved session expired. Reconnect before sending RFIs to Procore."
        case .failed(let message):
            message
        case .disconnected:
            user?.lastAuthError ?? "Connect Procore before syncing field work."
        case .signedOut:
            "Connect Procore to load projects and sync RFIs."
        }
    }

    var reconnectTitle: String {
        switch authState {
        case .connected:
            "Reconnect"
        default:
            "Connect"
        }
    }
}
