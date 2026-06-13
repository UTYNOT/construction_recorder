import SwiftUI

struct ProjectFeedView: View {
    enum Action {
        case recordingCaptured(RecordingController.Capture)
        case openRFI(RFI)
        case openVoiceNote(VoiceNote)
        case deleteVoiceNote(VoiceNote)
        case deleteRFI(RFI)
        case openSettings
        case changeProject
    }

    private enum DeleteTarget: Identifiable {
        case voiceNote(VoiceNote)
        case rfi(RFI)

        var id: String {
            switch self {
            case .voiceNote(let note): "note-\(note.localID)"
            case .rfi(let rfi): "rfi-\(rfi.localID)"
            }
        }
    }

    enum Tab {
        case record
        case activity
    }

    var project: Project
    var rfis: [RFI]
    var voiceNotes: [VoiceNote]
    var syncState: SyncStrip.State
    var audioRecorderService: AudioRecorderService
    @Binding var tab: Tab
    var onAction: (Action) -> Void

    @State private var pendingDelete: DeleteTarget?

    /// Every recording is listed — good or bad, converted to an RFI or not — so
    /// the field user can always replay, edit, or keep talking into any note.
    private var recordings: [VoiceNote] {
        voiceNotes
    }

    var body: some View {
        VStack(spacing: 0) {
            AppHeader(title: "Obli", subtitle: "\(project.code) · \(project.name)") {
                HStack(spacing: ObliSpacing.sm) {
                    headerButton(systemImage: "building.2") { onAction(.changeProject) }
                    headerButton(systemImage: "gearshape") { onAction(.openSettings) }
                }
            }

            TabView(selection: $tab) {
                recordTab
                    .tabItem { Label("Record", systemImage: "mic.fill") }
                    .tag(Tab.record)

                activityTab
                    .tabItem { Label("Activity", systemImage: "tray.full") }
                    .tag(Tab.activity)
            }
            .tint(ObliColors.fieldGreen)
        }
        .confirmationDialog(
            deleteDialogTitle,
            isPresented: deleteDialogBinding,
            titleVisibility: .visible,
            presenting: pendingDelete
        ) { target in
            Button("Delete", role: .destructive) {
                switch target {
                case .voiceNote(let note): onAction(.deleteVoiceNote(note))
                case .rfi(let rfi): onAction(.deleteRFI(rfi))
                }
                pendingDelete = nil
            }
            Button("Cancel", role: .cancel) { pendingDelete = nil }
        } message: { target in
            switch target {
            case .voiceNote: Text("This deletes the recording and its audio. Any RFI it created is kept.")
            case .rfi: Text("This deletes the RFI draft/record locally. The recording is kept. (Already-submitted RFIs remain in Procore.)")
            }
        }
    }

    private var deleteDialogTitle: String {
        switch pendingDelete {
        case .voiceNote: "Delete this recording?"
        case .rfi: "Delete this RFI?"
        case nil: ""
        }
    }

    private var deleteDialogBinding: Binding<Bool> {
        Binding {
            pendingDelete != nil
        } set: { isPresented in
            if !isPresented { pendingDelete = nil }
        }
    }

    private var recordTab: some View {
        VStack(spacing: 0) {
            SyncStrip(state: syncState)

            // Equal flexible space above/below keeps the mic vertically centered —
            // the focal point sits where a foreman's thumb naturally lands, and it
            // stays centered across iPhone sizes (SE through Pro Max).
            Spacer(minLength: ObliSpacing.lg)

            RecordTabCapture(
                service: audioRecorderService,
                projectID: project.localID,
                onCaptured: { onAction(.recordingCaptured($0)) }
            )
            .id(project.localID)

            Spacer(minLength: ObliSpacing.lg)

            // Supporting context + list link sit at the bottom so they don't push
            // the mic off-center.
            VStack(spacing: ObliSpacing.md) {
                Text("Obli turns your note into an RFI you can review before it goes to Procore — no trip back to the office.")
                    .font(ObliTypography.body(13))
                    .foregroundStyle(ObliColors.slate600)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)

                if !recordings.isEmpty || !rfis.isEmpty {
                    Button {
                        tab = .activity
                    } label: {
                        Label("View \(recordings.count + rfis.count) recording\(recordings.count + rfis.count == 1 ? "" : "s") & RFIs", systemImage: "tray.full")
                            .font(ObliTypography.body(14, weight: .semibold))
                            .foregroundStyle(ObliColors.blueprintBlue)
                            .frame(minHeight: ObliSpacing.tapTarget)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(ObliSpacing.lg)
    }

    private var activityTab: some View {
        Group {
            if recordings.isEmpty && rfis.isEmpty {
                ScrollView { emptyState.padding(ObliSpacing.lg) }
            } else {
                List {
                    if !recordings.isEmpty {
                        Section {
                            ForEach(recordings) { note in
                                activityRow(deleteLabel: "Delete recording") {
                                    onAction(.openVoiceNote(note))
                                } label: {
                                    VoiceNoteRow(note: note)
                                } delete: {
                                    pendingDelete = .voiceNote(note)
                                }
                            }
                        } header: { sectionHeader("RECORDINGS") }
                    }

                    if !rfis.isEmpty {
                        Section {
                            ForEach(rfis) { rfi in
                                activityRow(deleteLabel: "Delete RFI") {
                                    onAction(.openRFI(rfi))
                                } label: {
                                    RFICardView(rfi: rfi)
                                } delete: {
                                    pendingDelete = .rfi(rfi)
                                }
                            }
                        } header: { sectionHeader("RFIS") }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .environment(\.defaultMinListRowHeight, 1)
            }
        }
    }

    /// A swipe-to-delete row that stays card-styled (clear list chrome).
    private func activityRow<RowContent: View>(
        deleteLabel: String,
        open: @escaping () -> Void,
        @ViewBuilder label: () -> RowContent,
        delete: @escaping () -> Void
    ) -> some View {
        Button(action: open) { label() }
            .buttonStyle(.plain)
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 6, leading: ObliSpacing.lg, bottom: 6, trailing: ObliSpacing.lg))
            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button(role: .destructive, action: delete) {
                    Label("Delete", systemImage: "trash")
                }
                .tint(ObliColors.brickRed)
            }
            .contextMenu {
                Button(deleteLabel, systemImage: "trash", role: .destructive, action: delete)
            }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(ObliTypography.mono(11, weight: .semibold))
            .foregroundStyle(ObliColors.slate600)
            .textCase(nil)
            .listRowInsets(EdgeInsets(top: ObliSpacing.md, leading: ObliSpacing.lg, bottom: 4, trailing: ObliSpacing.lg))
    }

    private var emptyState: some View {
        VStack(spacing: ObliSpacing.md) {
            Image(systemName: "waveform")
                .font(.system(size: 36, weight: .semibold))
                .foregroundStyle(ObliColors.slate400)
            Text("No recordings yet")
                .font(ObliTypography.body(16, weight: .semibold))
                .foregroundStyle(ObliColors.slate800)
            Text("Switch to Record and capture your first jobsite note.")
                .font(ObliTypography.body(14))
                .foregroundStyle(ObliColors.slate600)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, ObliSpacing.xl)
    }

    private func headerButton(systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .frame(width: ObliSpacing.tapTarget, height: ObliSpacing.tapTarget)
        }
        .buttonStyle(.plain)
        .foregroundStyle(ObliColors.slate600)
        .background(ObliColors.slate100)
        .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))
    }
}

private struct VoiceNoteRow: View {
    var note: VoiceNote

    private var durationText: String {
        let total = Int(note.durationSeconds.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    private var transcriptIsEmpty: Bool {
        note.transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var badge: (title: String, tone: ObliBadge.Tone) {
        switch RecordingDisplayPolicy.badge(for: note) {
        case .transcribed: ("Transcribed", .green)
        case .needsTranscription: ("Needs transcript", .yellow)
        case .convertedToRFI: ("RFI created", .blue)
        }
    }

    private var accentColor: Color {
        switch RecordingDisplayPolicy.badge(for: note) {
        case .transcribed: ObliColors.fieldGreen
        case .needsTranscription: ObliColors.cautionYellow
        case .convertedToRFI: ObliColors.blueprintBlue
        }
    }

    var body: some View {
        ObliCard(accent: accentColor) {
            VStack(alignment: .leading, spacing: ObliSpacing.sm) {
                HStack(spacing: ObliSpacing.sm) {
                    ObliBadge(title: badge.title, tone: badge.tone)
                    if !note.attachments.isEmpty {
                        Label("\(note.attachments.count)", systemImage: "paperclip")
                            .font(ObliTypography.mono(11, weight: .semibold))
                            .foregroundStyle(ObliColors.slate600)
                    }
                    Spacer()
                    Text(durationText)
                        .font(ObliTypography.mono(12, weight: .semibold))
                        .foregroundStyle(ObliColors.slate600)
                    Text(note.updatedAt, format: .relative(presentation: .named))
                        .font(ObliTypography.body(12))
                        .foregroundStyle(ObliColors.slate400)
                }

                Text(transcriptIsEmpty ? "No transcript yet — tap to transcribe or record more." : note.transcript)
                    .font(ObliTypography.body(15))
                    .foregroundStyle(transcriptIsEmpty ? ObliColors.slate400 : ObliColors.slate800)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

private struct RecordTabCapture: View {
    let service: AudioRecorderService
    let projectID: UUID
    let onCaptured: (RecordingController.Capture) -> Void
    @State private var controller: RecordingController

    init(service: AudioRecorderService, projectID: UUID, onCaptured: @escaping (RecordingController.Capture) -> Void) {
        self.service = service
        self.projectID = projectID
        self.onCaptured = onCaptured
        _controller = State(initialValue: RecordingController(service: service, projectID: projectID))
    }

    var body: some View {
        CaptureView(controller: controller, onCaptured: onCaptured)
            .frame(maxWidth: .infinity)
            .padding(.vertical, ObliSpacing.lg)
            .padding(.horizontal, ObliSpacing.lg)
            .background(ObliColors.surface)
            .overlay(
                RoundedRectangle(cornerRadius: ObliSpacing.cardRadius)
                    .stroke(ObliColors.slate200, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.cardRadius))
    }
}
