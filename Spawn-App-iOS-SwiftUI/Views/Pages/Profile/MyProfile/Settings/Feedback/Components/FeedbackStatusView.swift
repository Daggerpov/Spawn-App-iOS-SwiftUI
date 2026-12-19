import SwiftUI

// MARK: - Feedback Status Component
struct FeedbackStatusView: View {
	var viewModel: FeedbackViewModel
	var onSuccess: () -> Void
	/// Offered after a successful send, so people can find what they just sent.
	var onSeeFeedback: (() -> Void)? = nil
	@Environment(\.colorScheme) private var colorScheme

	var body: some View {
		VStack(spacing: 8) {
			if let successMessage = viewModel.successMessage {
				HStack {
					Image(systemName: "checkmark.circle.fill")
						.font(.system(size: 16))
					Text(successMessage)
						.font(.body)
				}
				.foregroundColor(successColor)
				.padding(.horizontal, 16)
				.padding(.vertical, 12)
				.background(
					RoundedRectangle(cornerRadius: 8)
						.fill(successColor.opacity(0.1))
						.overlay(
							RoundedRectangle(cornerRadius: 8)
								.stroke(successColor.opacity(0.3), lineWidth: 1)
						)
				)
				.task {
					// Dismiss after showing the success message, leaving time to tap "See your feedback"
					try? await Task.sleep(for: .seconds(6))
					guard !Task.isCancelled else { return }
					onSuccess()
				}

				if let onSeeFeedback {
					Button(action: onSeeFeedback) {
						HStack(spacing: 6) {
							Text("See your feedback")
								.font(.onestSemiBold(size: 15))
							Image(systemName: "chevron.right")
								.font(.system(size: 12, weight: .semibold))
						}
						.foregroundColor(universalAccentColor)
						.padding(.vertical, 8)
					}
				}
			}

			if let errorMessage = viewModel.errorMessage {
				HStack {
					Image(systemName: "exclamationmark.circle.fill")
						.font(.system(size: 16))
					Text(errorMessage)
						.font(.body)
				}
				.foregroundColor(errorColor)
				.padding(.horizontal, 16)
				.padding(.vertical, 12)
				.background(
					RoundedRectangle(cornerRadius: 8)
						.fill(errorColor.opacity(0.1))
						.overlay(
							RoundedRectangle(cornerRadius: 8)
								.stroke(errorColor.opacity(0.3), lineWidth: 1)
						)
				)
			}
		}
		.padding(.horizontal)
	}

	private var successColor: Color {
		colorScheme == .dark ? Color.green.opacity(0.8) : Color.green
	}

	private var errorColor: Color {
		colorScheme == .dark ? Color.red.opacity(0.8) : Color.red
	}
}

// MARK: - Link to the user's past feedback
struct YourFeedbackLinkRow: View {
	let action: () -> Void

	var body: some View {
		Button(action: action) {
			HStack {
				Image(systemName: "text.bubble")
					.font(.system(size: 18))
					.foregroundColor(universalAccentColor)
					.frame(width: 24, height: 24)

				Text("Your feedback")
					.font(.body)
					.foregroundColor(universalAccentColor)

				Spacer()

				Image(systemName: "chevron.right")
					.font(.system(size: 14))
					.foregroundColor(.gray)
			}
			.padding(.horizontal)
			.frame(height: 44)
			.background(Color.secondary.opacity(0.1))
			.cornerRadius(10)
		}
		.buttonStyle(.plain)
	}
}
