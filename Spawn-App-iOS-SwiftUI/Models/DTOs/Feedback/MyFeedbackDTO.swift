//
//  MyFeedbackDTO.swift
//  Spawn-App-iOS-SwiftUI
//
//  One row of the signed-in user's own feedback, from `GET /api/v1/feedback/mine`.
//

import Foundation

/// Where a piece of feedback is at, as the server reports it.
enum FeedbackStatus: String, Codable, Sendable {
	case pending = "PENDING"
	case inProgress = "IN_PROGRESS"
	case resolved = "RESOLVED"

	/// What the status chip says.
	var label: String {
		switch self {
		case .pending: return "Received"
		case .inProgress: return "In progress"
		case .resolved: return "Resolved"
		}
	}

	init(from decoder: Decoder) throws {
		let raw = try decoder.singleValueContainer().decode(String.self)
		// A status this version doesn't know yet reads as "Received" rather than failing the whole list.
		self = FeedbackStatus(rawValue: raw.uppercased()) ?? .pending
	}
}

extension FeedbackType {
	/// Short name for the list ("Bug", "Feature request", "Feedback").
	var listLabel: String {
		switch self {
		case .BUG: return "Bug"
		case .FEATURE_REQUEST: return "Feature request"
		case .GENERAL_FEEDBACK: return "Feedback"
		}
	}
}

struct MyFeedbackDTO: Codable, Identifiable, Equatable, Sendable {
	let id: UUID
	let type: FeedbackType
	let message: String
	let status: FeedbackStatus
	/// Note written when the item was resolved (already stripped of links by the server).
	let resolutionComment: String?
	let imageUrl: String?
	let submittedAt: Date
	let resolvedAt: Date?

	init(
		id: UUID = UUID(), type: FeedbackType, message: String, status: FeedbackStatus,
		resolutionComment: String? = nil, imageUrl: String? = nil, submittedAt: Date, resolvedAt: Date? = nil
	) {
		self.id = id
		self.type = type
		self.message = message
		self.status = status
		self.resolutionComment = resolutionComment
		self.imageUrl = imageUrl
		self.submittedAt = submittedAt
		self.resolvedAt = resolvedAt
	}

	init(from decoder: Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		id = try container.decode(UUID.self, forKey: .id)
		// An unknown type reads as general feedback rather than failing the whole list.
		let rawType = try container.decodeIfPresent(String.self, forKey: .type) ?? ""
		type = FeedbackType(rawValue: rawType.uppercased()) ?? .GENERAL_FEEDBACK
		message = try container.decodeIfPresent(String.self, forKey: .message) ?? ""
		status = try container.decodeIfPresent(FeedbackStatus.self, forKey: .status) ?? .pending
		resolutionComment = try container.decodeIfPresent(String.self, forKey: .resolutionComment)
		imageUrl = try container.decodeIfPresent(String.self, forKey: .imageUrl)
		submittedAt = try container.decode(Date.self, forKey: .submittedAt)
		resolvedAt = try container.decodeIfPresent(Date.self, forKey: .resolvedAt)
	}

	/// The resolution note as shown to the user: only for resolved items, links stripped, nil when nothing is left.
	var displayNote: String? {
		guard status == .resolved else { return nil }
		return FeedbackNoteSanitizer.sanitize(resolutionComment)
	}

	var imageURL: URL? {
		guard let imageUrl, !imageUrl.isEmpty else { return nil }
		return URL(string: imageUrl)
	}
}

/// Resolution notes often carry PR links, which mean nothing to the person who sent the feedback.
/// The server already strips them; this keeps an older or misbehaving server from leaking one into the UI.
enum FeedbackNoteSanitizer {
	static func sanitize(_ note: String?) -> String? {
		guard var text = note else { return nil }
		// Parenthesised links first (with the space before them), then any bare link.
		text = text.replacingOccurrences(of: #"\s*\(https?://[^)]*\)"#, with: "", options: .regularExpression)
		text = text.replacingOccurrences(of: #"https?://\S+"#, with: "", options: .regularExpression)
		// Whitespace, then punctuation left dangling by the removal ("( )", a trailing " :").
		text = text.replacingOccurrences(of: #"\(\s*\)"#, with: "", options: .regularExpression)
		text = text.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
		text = text.trimmingCharacters(in: .whitespacesAndNewlines)
		text = text.replacingOccurrences(of: #"[\s:;,\-–—]+$"#, with: "", options: .regularExpression)
		return text.isEmpty ? nil : text
	}
}

#if DEBUG
	extension MyFeedbackDTO {
		/// Sample rows for previews, mock mode and screenshots (`-spawnMockFeedback` launch argument).
		static var samples: [MyFeedbackDTO] {
			let day: TimeInterval = 86_400
			let now = Date()
			return [
				MyFeedbackDTO(
					type: .BUG,
					message:
						"The map pins sometimes jump back to the old spot after I move the activity location, and I have to restart the app to see the new one.",
					status: .resolved,
					resolutionComment: "Fixed in version 2.18. Pins now move as soon as you save.",
					submittedAt: now.addingTimeInterval(-9 * day), resolvedAt: now.addingTimeInterval(-1 * day)),
				MyFeedbackDTO(
					type: .FEATURE_REQUEST,
					message: "Let me pick recent places when I choose where an activity is happening.",
					status: .inProgress,
					submittedAt: now.addingTimeInterval(-4 * day)),
				MyFeedbackDTO(
					type: .GENERAL_FEEDBACK,
					message: "Love the app, my friends and I use it every weekend.",
					status: .pending,
					submittedAt: now.addingTimeInterval(-1 * day)),
			]
		}
	}
#endif
