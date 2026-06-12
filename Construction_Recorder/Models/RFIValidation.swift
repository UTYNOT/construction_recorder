import Foundation

enum RFIRequiredField: String, CaseIterable, Identifiable {
    case subject
    case question
    case dueDate
    case rfiManager
    case assignees

    var id: String { rawValue }

    var label: String {
        switch self {
        case .subject: "Subject"
        case .question: "Question"
        case .dueDate: "Due date"
        case .rfiManager: "RFI manager"
        case .assignees: "Assignees"
        }
    }
}

struct RFIValidationResult {
    let missingRequiredFields: [RFIRequiredField]

    var isReadyForSubmit: Bool {
        missingRequiredFields.isEmpty
    }

    var missingCount: Int {
        missingRequiredFields.count
    }

    var missingSummary: String {
        missingRequiredFields.map(\.label).joined(separator: ", ")
    }
}

enum RFIValidator {
    static func validateForSubmit(
        subject: String,
        question: String,
        dueDate: Date?,
        rfiManager: String,
        assignees: String
    ) -> RFIValidationResult {
        var missingFields: [RFIRequiredField] = []

        if subject.trimmedForValidation.isEmpty {
            missingFields.append(.subject)
        }

        if question.trimmedForValidation.isEmpty {
            missingFields.append(.question)
        }

        if dueDate == nil {
            missingFields.append(.dueDate)
        }

        if rfiManager.trimmedForValidation.isEmpty {
            missingFields.append(.rfiManager)
        }

        if assignees.trimmedForValidation.isEmpty {
            missingFields.append(.assignees)
        }

        return RFIValidationResult(missingRequiredFields: missingFields)
    }
}

private extension String {
    var trimmedForValidation: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
