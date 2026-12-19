import SwiftUI

struct InAppNotificationView: View {
	let title: String
	let message: String
	let notificationType: NotificationType
	let onDismiss: () -> Void
	/// Tapping the banner runs this instead of just dismissing it (e.g. open the screen the push is about).
	var onTap: (() -> Void)? = nil

	@Environment(\.colorScheme) var colorScheme

	var body: some View {
		HStack(spacing: 12) {
			if let statusIcon {
				Image(statusIcon)
					.frame(width: 32, height: 32)
					.accessibilityHidden(true)
			} else {
				Circle()
					.fill(profileIconColor.opacity(0.5))
					.frame(width: 36, height: 36)
					.shadow(
						color: Color.black.opacity(0.25),
						radius: 3.22,
						y: 1.29
					)
			}

			// Text content
			VStack(alignment: .leading, spacing: 2) {
				Text(title)
					.font(.custom("Onest", size: 11).weight(.medium))
					.foregroundColor(titleColor)

				Text(message)
					.font(.custom("Onest", size: 16).weight(.bold))
					.foregroundColor(messageColor)
					.lineLimit(2)
			}

			Spacer()
		}
		.padding(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
		.frame(maxWidth: .infinity)
		.background(backgroundColor)
		.cornerRadius(12)
		.overlay {
			if let statusColor {
				RoundedRectangle(cornerRadius: 12)
					.strokeBorder(statusColor, lineWidth: 1)
			}
		}
		.shadow(
			color: Color.black.opacity(0.25),
			radius: 8,
			y: 2
		)
		.onTapGesture {
			if let onTap {
				onTap()
			} else {
				onDismiss()
			}
		}
		.gesture(
			DragGesture()
				.onEnded { value in
					if value.translation.height < -50 {
						onDismiss()
					}
				}
		)
	}

	// MARK: - Color Helpers

	private var statusIcon: String? {
		switch notificationType {
		case .success: return "notification_success"
		case .error: return "notification_error"
		default: return nil
		}
	}

	private var statusColor: Color? {
		switch notificationType {
		case .success: return Color(hex: "339E7C")
		case .error: return Color(hex: "FF4664")
		default: return nil
		}
	}

	private var backgroundColor: Color {
		switch notificationType {
		case .success: return Color(hex: "B0FBDD")
		case .error: return Color(hex: "FFD4DB")
		default: break
		}

		switch colorScheme {
		case .dark:
			return Color(red: 0.24, green: 0.23, blue: 0.23)
		case .light:
			return Color(red: 0.95, green: 0.93, blue: 0.93)
		@unknown default:
			return Color(red: 0.95, green: 0.93, blue: 0.93)
		}
	}

	private var titleColor: Color {
		if let statusColor { return statusColor.opacity(0.8) }

		switch colorScheme {
		case .dark:
			return Color.white.opacity(0.60)
		case .light:
			return Color.black.opacity(0.60)
		@unknown default:
			return Color.black.opacity(0.60)
		}
	}

	private var messageColor: Color {
		if let statusColor { return statusColor }

		switch colorScheme {
		case .dark:
			return Color.white.opacity(0.80)
		case .light:
			return Color.black.opacity(0.80)
		@unknown default:
			return Color.black.opacity(0.80)
		}
	}

	private var profileIconColor: Color {
		switch notificationType {
		case .friendRequest:
			return Color(red: 0.33, green: 0.42, blue: 0.93)  // Blue
		case .activityInvite:
			return Color(red: 1, green: 0.45, blue: 0.44)  // Coral
		case .activityUpdate:
			return Color(red: 0.50, green: 0.23, blue: 0.27)  // Maroon
		case .chat:
			return Color(red: 0.35, green: 0.93, blue: 0.88)  // Teal
		case .welcome:
			return Color(red: 0.87, green: 0.61, blue: 1)  // Purple
		case .feedbackResolved:
			return Color(red: 0.22, green: 0.78, blue: 0.30)  // Green
		case .error:
			return Color(red: 0.93, green: 0.26, blue: 0.26)  // Red
		case .success:
			return Color(red: 0.22, green: 0.78, blue: 0.30)  // Green
		}
	}
}

// MARK: - Preview
#Preview {
	VStack(spacing: 16) {
		InAppNotificationView(
			title: "New Activity Update",
			message: "Chill has been updated by Dhrishty",
			notificationType: .activityUpdate,
			onDismiss: {}
		)
		.preferredColorScheme(.light)

		InAppNotificationView(
			title: "Friend Request",
			message: "John wants to be your friend",
			notificationType: .friendRequest,
			onDismiss: {}
		)
		.preferredColorScheme(.dark)
	}
	.padding()
	.background(Color.gray.opacity(0.1))
}
