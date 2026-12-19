import SwiftUI

/// Small pill showing where a piece of feedback is at: Received, In progress or Resolved.
struct FeedbackStatusChip: View {
	let status: FeedbackStatus

	var body: some View {
		Text(status.label)
			.font(.onestSemiBold(size: 12))
			.foregroundColor(color)
			.padding(.horizontal, 10)
			.padding(.vertical, 4)
			.background(Capsule().fill(color.opacity(0.15)))
			.accessibilityLabel("Status: \(status.label)")
	}

	private var color: Color {
		switch status {
		case .pending: return Color(red: 0.33, green: 0.42, blue: 0.93)  // Blue, same as friend requests
		case .inProgress: return Color(red: 0.93, green: 0.55, blue: 0.10)  // Amber
		case .resolved: return Color(red: 0.13, green: 0.60, blue: 0.40)  // Green, readable on light and dark
		}
	}
}

/// The resolution note, shown under resolved items.
struct FeedbackResolutionNote: View {
	let note: String
	var lineLimit: Int? = nil

	var body: some View {
		HStack(alignment: .top, spacing: 8) {
			Image(systemName: "checkmark.seal.fill")
				.font(.system(size: 14))
				.foregroundColor(Color(red: 0.13, green: 0.60, blue: 0.40))
				.padding(.top, 2)
			Text(note)
				.font(.onestMedium(size: 14))
				.foregroundColor(universalAccentColor)
				.lineLimit(lineLimit)
				.multilineTextAlignment(.leading)
				.frame(maxWidth: .infinity, alignment: .leading)
		}
		.padding(12)
		.background(
			RoundedRectangle(cornerRadius: 8)
				.fill(Color(red: 0.13, green: 0.60, blue: 0.40).opacity(0.12))
		)
	}
}
