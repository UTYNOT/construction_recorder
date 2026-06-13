import SwiftUI

struct ReviewRFIView: View {
    enum Action {
        case cancel
        case saveDraft
        case acceptAIContext
        case logNoteInstead
        case preview
        case saveChanges
    }

    @Bindable var rfi: RFI
    var rfiManagers: [DirectoryPerson] = []
    var assigneePeople: [DirectoryPerson] = []
    var savedLocations: [String] = []
    var isEditingExisting = false
    var onAction: (Action) -> Void

    private var validationResult: RFIValidationResult {
        rfi.validationResult
    }

    private var missingRequiredCount: Int {
        validationResult.missingCount
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: ObliSpacing.md) {
                Button {
                    onAction(.cancel)
                } label: {
                    Image(systemName: "xmark")
                        .frame(width: ObliSpacing.tapTarget, height: ObliSpacing.tapTarget)
                }
                .buttonStyle(.plain)
                .foregroundStyle(ObliColors.slate600)

                VStack(alignment: .leading, spacing: 2) {
                    Text(isEditingExisting ? "Edit RFI" : "Review RFI")
                        .font(ObliTypography.title())
                    Text(isEditingExisting ? "Editing · \(rfi.procoreNumber ?? "RFI")" : "New RFI · Draft")
                        .font(ObliTypography.mono(11))
                        .foregroundStyle(ObliColors.slate600)
                }

                Spacer()
                ObliBadge(title: rfi.status.rawValue, tone: .amber)
            }
            .padding(ObliSpacing.lg)
            .background(ObliColors.surface)
            .overlay(alignment: .bottom) {
                Rectangle().fill(ObliColors.slate200).frame(height: 1)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: ObliSpacing.lg) {
                    SummaryBanner(missingRequiredCount: missingRequiredCount, fieldsFilled: rfi.fields.filter { $0.source != .required }.count)

                    AIContextCard(rfi: rfi) {
                        onAction(.acceptAIContext)
                    } onLogNote: {
                        onAction(.logNoteInstead)
                    }

                    ReviewField(title: "Subject", text: $rfi.subject, isRequired: true, source: .fromNote)
                    ReviewTextField(title: "Question", text: $rfi.question, isRequired: true, source: .obli)

                    if !rfi.attachments.isEmpty {
                        AttachmentEvidenceCard(attachments: rfi.attachments)
                    }

                    VStack(alignment: .leading, spacing: ObliSpacing.md) {
                        Label(
                            missingRequiredCount > 0 ? "Needs your input" : "Confirm details",
                            systemImage: missingRequiredCount > 0 ? "exclamationmark.triangle" : "checkmark.circle"
                        )
                        .font(ObliTypography.body(14, weight: .semibold))
                        .foregroundStyle(missingRequiredCount > 0 ? ObliColors.amber : ObliColors.fieldGreen)

                        DatePicker(
                            "Due date",
                            selection: dueDateBinding,
                            displayedComponents: .date
                        )
                        .font(ObliTypography.body(15, weight: .medium))
                        .tint(ObliColors.amber)
                        .frame(minHeight: ObliSpacing.tapTarget)
                        .padding(.horizontal, ObliSpacing.md)
                        .background(ObliColors.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: ObliSpacing.controlRadius)
                                .stroke(ObliColors.slate200, lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))

                        PickableReviewField(
                            title: "RFI manager",
                            text: rfiManagerBinding,
                            people: rfiManagers,
                            isRequired: true,
                            source: rfi.rfiManagerProcoreID == nil ? .required : .procore
                        ) { person in
                            rfi.rfiManager = person.name
                            rfi.rfiManagerProcoreID = person.id
                        }
                        PickableReviewField(
                            title: "Assignees",
                            text: assigneesBinding,
                            people: assigneePeople,
                            isRequired: true,
                            source: rfi.assigneeProcoreIDs.isEmpty ? .required : .procore
                        ) { person in
                            rfi.assignees = person.name
                            rfi.assigneeProcoreIDs = [person.id]
                        }
                    }
                    .padding(ObliSpacing.lg)
                    .background(ObliColors.amberLight)
                    .overlay(
                        RoundedRectangle(cornerRadius: ObliSpacing.cardRadius)
                            .stroke(ObliColors.amberBorder, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.cardRadius))

                    VStack(alignment: .leading, spacing: ObliSpacing.md) {
                        Text("FROM YOUR VOICE NOTE")
                            .font(ObliTypography.mono(11, weight: .semibold))
                            .foregroundStyle(ObliColors.slate600)

                        LocationReviewField(text: $rfi.location, savedLocations: savedLocations)
                        ReviewField(title: "Specification", text: $rfi.specification, source: .obli)
                        ReviewField(title: "Drawing", text: $rfi.drawing, source: .fromNote)
                        ReviewField(title: "Responsible contractor", text: $rfi.responsibleContractor, source: .procore)
                        ReviewField(title: "Cost impact", text: $rfi.costImpact, source: .obli)
                        ReviewField(title: "Schedule impact", text: $rfi.scheduleImpact, source: .fromNote)
                    }

                    Text("Tap any field to edit before submitting.")
                        .font(ObliTypography.body(12))
                        .foregroundStyle(ObliColors.slate600)
                        .frame(maxWidth: .infinity, alignment: .center)

                    if !validationResult.isReadyForSubmit {
                        Text("Missing: \(validationResult.missingSummary)")
                            .font(ObliTypography.body(12, weight: .medium))
                            .foregroundStyle(ObliColors.brickRed)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
                .padding(ObliSpacing.lg)
                .padding(.bottom, 112)
            }

            VStack(spacing: ObliSpacing.sm) {
                if isEditingExisting {
                    ObliButton(
                        title: missingRequiredCount == 0 ? "Save changes" : "Add \(missingRequiredCount) required field\(missingRequiredCount == 1 ? "" : "s")",
                        systemImage: "checkmark",
                        isDisabled: missingRequiredCount > 0
                    ) {
                        onAction(.saveChanges)
                    }

                    Button("Cancel") {
                        onAction(.cancel)
                    }
                    .font(ObliTypography.body(14, weight: .semibold))
                    .foregroundStyle(ObliColors.slate600)
                    .frame(minHeight: ObliSpacing.tapTarget)
                } else {
                    ObliButton(
                        title: missingRequiredCount == 0 ? "Preview Procore RFI" : "Add \(missingRequiredCount) required field\(missingRequiredCount == 1 ? "" : "s")",
                        systemImage: "doc.text.magnifyingglass",
                        isDisabled: missingRequiredCount > 0
                    ) {
                        onAction(.preview)
                    }

                    Button("Save draft") {
                        onAction(.saveDraft)
                    }
                    .font(ObliTypography.body(14, weight: .semibold))
                    .foregroundStyle(ObliColors.slate600)
                    .frame(minHeight: ObliSpacing.tapTarget)
                }
            }
            .padding(ObliSpacing.lg)
            .background(ObliColors.surface)
            .overlay(alignment: .top) {
                Rectangle().fill(ObliColors.slate200).frame(height: 1)
            }
        }
        .navigationBarBackButtonHidden(true)
    }

    private var dueDateBinding: Binding<Date> {
        Binding {
            rfi.dueDate ?? Calendar.current.date(byAdding: .day, value: 3, to: Date()) ?? Date()
        } set: { newValue in
            rfi.dueDate = newValue
        }
    }

    private var rfiManagerBinding: Binding<String> {
        Binding {
            rfi.rfiManager
        } set: { newValue in
            if newValue != rfi.rfiManager {
                rfi.rfiManagerProcoreID = nil
            }
            rfi.rfiManager = newValue
        }
    }

    private var assigneesBinding: Binding<String> {
        Binding {
            rfi.assignees
        } set: { newValue in
            if newValue != rfi.assignees {
                rfi.assigneeProcoreIDs = []
            }
            rfi.assignees = newValue
        }
    }
}

private struct SummaryBanner: View {
    var missingRequiredCount: Int
    var fieldsFilled: Int

    var body: some View {
        HStack(alignment: .top, spacing: ObliSpacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: 7)
                    .fill(ObliColors.slate950)
                    .frame(width: 28, height: 28)
                Image("ObliMark")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 18, height: 18)
            }

            Text(summary)
                .font(ObliTypography.body(13, weight: .medium))
                .foregroundStyle(ObliColors.slate800)
                .lineSpacing(3)
        }
        .padding(ObliSpacing.md)
        .background(ObliColors.amberLight)
        .overlay(
            RoundedRectangle(cornerRadius: ObliSpacing.cardRadius)
                .stroke(ObliColors.amberBorder, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.cardRadius))
    }

    private var summary: String {
        if missingRequiredCount == 0 {
            "Obli filled \(fieldsFilled) fields from your note. All required fields are ready."
        } else {
            "Obli filled \(fieldsFilled) fields from your note. \(missingRequiredCount) required field\(missingRequiredCount == 1 ? "" : "s") still need\(missingRequiredCount == 1 ? "s" : "") you."
        }
    }
}

private struct AIContextCard: View {
    @Bindable var rfi: RFI
    var onAccept: () -> Void
    var onLogNote: () -> Void

    var body: some View {
        ObliCard(accent: rfi.aiContextAccepted ? ObliColors.blueprintBlue : ObliColors.cautionYellow) {
            VStack(alignment: .leading, spacing: ObliSpacing.md) {
                HStack {
                    Label("Procore context", systemImage: "building.2")
                        .font(ObliTypography.mono(11, weight: .semibold))
                        .foregroundStyle(ObliColors.slate600)
                    Spacer()
                    SourceChip(source: .procore)
                }

                Text(rfi.aiContextSummary.isEmpty ? "Obli did not find related Procore context for this draft yet." : rfi.aiContextSummary)
                    .font(ObliTypography.body(14))
                    .foregroundStyle(ObliColors.slate800)
                    .lineSpacing(3)

                if !rfi.aiContextSource.isEmpty {
                    Text(rfi.aiContextSource)
                        .font(ObliTypography.mono(11))
                        .foregroundStyle(ObliColors.slate600)
                }

                if !rfi.loggedNote.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Logged note")
                            .font(ObliTypography.mono(11, weight: .semibold))
                            .foregroundStyle(ObliColors.slate600)
                        Text(rfi.loggedNote)
                            .font(ObliTypography.body(13))
                            .foregroundStyle(ObliColors.slate800)
                    }
                    .padding(ObliSpacing.md)
                    .background(ObliColors.slate100)
                    .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))
                }

                HStack(spacing: ObliSpacing.md) {
                    ObliButton(title: "Use context", systemImage: "checkmark", variant: .secondary) {
                        onAccept()
                    }
                    ObliButton(title: "Log note instead", systemImage: "square.and.pencil", variant: .secondary) {
                        onLogNote()
                    }
                }
            }
        }
    }
}

private struct ReviewField: View {
    var title: String
    @Binding var text: String
    var placeholder = ""
    var isRequired = false
    var source: RFIFieldSource = .obli

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            FieldLabel(title: title, isRequired: isRequired)

            HStack(spacing: ObliSpacing.sm) {
                TextField(placeholder.isEmpty ? title : placeholder, text: $text)
                    .font(ObliTypography.body(15))
                    .textFieldStyle(.plain)

                SourceChip(source: source)
            }
            .frame(minHeight: ObliSpacing.tapTarget)
            .padding(.horizontal, ObliSpacing.md)
            .background(ObliColors.surface)
            .overlay(
                RoundedRectangle(cornerRadius: ObliSpacing.controlRadius)
                    .stroke(isRequired && text.isEmpty ? ObliColors.amberBorder : ObliColors.slate200, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))
        }
    }
}

/// A review field you can type into OR pick from live Procore people. Picking
/// sets the name + Procore ID together (so submit is always valid); typing keeps
/// the manual text via the provided binding.
private struct PickableReviewField: View {
    var title: String
    @Binding var text: String
    var people: [DirectoryPerson]
    var isRequired = false
    var source: RFIFieldSource = .obli
    var onPick: (DirectoryPerson) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            FieldLabel(title: title, isRequired: isRequired)

            HStack(spacing: ObliSpacing.sm) {
                TextField("Type or pick", text: $text)
                    .font(ObliTypography.body(15))
                    .textFieldStyle(.plain)

                if !people.isEmpty {
                    Menu {
                        ForEach(people) { person in
                            Button(person.name) { onPick(person) }
                        }
                    } label: {
                        Image(systemName: "person.crop.circle.badge.plus")
                            .font(.system(size: 18))
                            .foregroundStyle(ObliColors.amber)
                    }
                    .buttonStyle(.plain)
                }

                SourceChip(source: source)
            }
            .frame(minHeight: ObliSpacing.tapTarget)
            .padding(.horizontal, ObliSpacing.md)
            .background(ObliColors.surface)
            .overlay(
                RoundedRectangle(cornerRadius: ObliSpacing.controlRadius)
                    .stroke(isRequired && text.isEmpty ? ObliColors.amberBorder : ObliColors.slate200, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))
        }
    }
}

/// Location field with a quick-pick menu of the project's saved locations.
private struct LocationReviewField: View {
    @Binding var text: String
    var savedLocations: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            FieldLabel(title: "Location", isRequired: false)

            HStack(spacing: ObliSpacing.sm) {
                TextField("Type or pick a saved location", text: $text)
                    .font(ObliTypography.body(15))
                    .textFieldStyle(.plain)

                if !savedLocations.isEmpty {
                    Menu {
                        ForEach(savedLocations, id: \.self) { location in
                            Button(location) { text = location }
                        }
                    } label: {
                        Image(systemName: "mappin.circle")
                            .font(.system(size: 18))
                            .foregroundStyle(ObliColors.amber)
                    }
                    .buttonStyle(.plain)
                }

                SourceChip(source: .fromNote)
            }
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
}

private struct ReviewTextField: View {
    var title: String
    @Binding var text: String
    var isRequired = false
    var source: RFIFieldSource = .obli

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            FieldLabel(title: title, isRequired: isRequired)

            VStack(alignment: .trailing, spacing: ObliSpacing.sm) {
                TextEditor(text: $text)
                    .font(ObliTypography.body(15))
                    .frame(minHeight: 112)
                    .scrollContentBackground(.hidden)

                SourceChip(source: source)
            }
            .padding(ObliSpacing.md)
            .background(ObliColors.surface)
            .overlay(
                RoundedRectangle(cornerRadius: ObliSpacing.controlRadius)
                    .stroke(ObliColors.slate200, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: ObliSpacing.controlRadius))
        }
    }
}

private struct AttachmentEvidenceCard: View {
    var attachments: [Attachment]

    var body: some View {
        ObliCard {
            VStack(alignment: .leading, spacing: ObliSpacing.md) {
                HStack {
                    Label("Evidence", systemImage: "photo.on.rectangle")
                        .font(ObliTypography.mono(11, weight: .semibold))
                        .foregroundStyle(ObliColors.slate600)
                    Spacer()
                    ObliBadge(title: "\(attachments.count)", tone: .blue)
                }

                ForEach(attachments) { attachment in
                    HStack(spacing: ObliSpacing.md) {
                        RoundedRectangle(cornerRadius: ObliSpacing.controlRadius)
                            .fill(ObliColors.slate100)
                            .frame(width: 48, height: 48)
                            .overlay {
                                Image(systemName: "photo")
                                    .foregroundStyle(ObliColors.slate400)
                            }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(URL(fileURLWithPath: attachment.localFilePath).lastPathComponent)
                                .font(ObliTypography.body(13, weight: .medium))
                                .foregroundStyle(ObliColors.slate800)
                                .lineLimit(1)

                            Text(attachment.uploadState.rawValue)
                                .font(ObliTypography.mono(11))
                                .foregroundStyle(ObliColors.slate600)
                        }

                        Spacer()
                    }
                }
            }
        }
    }
}

private struct FieldLabel: View {
    var title: String
    var isRequired: Bool

    var body: some View {
        HStack(spacing: 4) {
            Text(title.uppercased())
                .font(ObliTypography.mono(11, weight: .semibold))
                .foregroundStyle(ObliColors.slate600)
            if isRequired {
                Text("*")
                    .font(ObliTypography.body(12, weight: .bold))
                    .foregroundStyle(ObliColors.brickRed)
            }
        }
    }
}
