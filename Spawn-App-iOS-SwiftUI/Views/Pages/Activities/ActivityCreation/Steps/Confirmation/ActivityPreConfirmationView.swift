import SwiftUI

struct ActivityPreConfirmationView: View {
	var viewModel: ActivityCreationViewModel = ActivityCreationViewModel.shared
	@ObservedObject var themeService = ThemeService.shared
	@Environment(\.colorScheme) var colorScheme
	let onCreateActivity: () -> Void
	let onBack: (() -> Void)?
	/// Tapping the time or the place jumps back to that step so it can be changed.
	var onEditTime: (() -> Void)? = nil
	var onEditLocation: (() -> Void)? = nil

	// MARK: - Adaptive Colors
	private var adaptiveBackgroundColor: Color {
		universalBackgroundColor(from: themeService, environment: colorScheme)
	}

	private var adaptiveTextColor: Color {
		universalAccentColor(from: themeService, environment: colorScheme)
	}

	private var adaptiveSecondaryTextColor: Color {
		switch colorScheme {
		case .dark:
			return Color(red: 0.56, green: 0.52, blue: 0.52)
		case .light:
			return Color(red: 0.52, green: 0.49, blue: 0.49)
		@unknown default:
			return Color(red: 0.52, green: 0.49, blue: 0.49)
		}
	}

	private var adaptiveCardBackgroundColor: Color {
		switch colorScheme {
		case .dark:
			return Color(red: 0.24, green: 0.23, blue: 0.23)
		case .light:
			return Color(red: 0.95, green: 0.93, blue: 0.93)
		@unknown default:
			return Color(red: 0.95, green: 0.93, blue: 0.93)
		}
	}

	private var adaptiveLoadingTextColor: Color {
		switch colorScheme {
		case .dark:
			return Color(red: 0.56, green: 0.52, blue: 0.52)
		case .light:
			return Color(red: 0.52, green: 0.49, blue: 0.49)
		@unknown default:
			return Color(red: 0.52, green: 0.49, blue: 0.49)
		}
	}

	var body: some View {
		VStack(spacing: 0) {
			// Header with back button and title
			headerView

			// Main content
			VStack(spacing: 0) {
				Spacer()

				// Activity card
				activityCardView
					.padding(.horizontal, screenEdgePadding())

				// Activity title
				Text(
					viewModel.activity.title?.isEmpty == false
						? viewModel.activity.title! : (viewModel.selectedActivityType?.title ?? "Morning Stroll")
				)
				.font(.onestSemiBold(size: 32))
				.foregroundColor(adaptiveTextColor)
				.multilineTextAlignment(.center)
				.padding(.top, 24)

				// Location and time as one centered line that wraps as a whole
				// (a non-breaking space keeps "@ 8:30 PM" together). Each part is tappable.
				Text(locationAndTimeText)
					.font(.onestMedium(size: 20))
					.foregroundColor(adaptiveSecondaryTextColor)
					.tint(adaptiveSecondaryTextColor)
					.multilineTextAlignment(.center)
					.padding(.top, 12)
					.environment(
						\.openURL,
						OpenURLAction { url in
							switch url.host {
							case "time": onEditTime?()
							case "location": onEditLocation?()
							default: break
							}
							return .handled
						})

				Spacer()

				// Create/Update Activity button
				ActivityNextStepButton(
					title: viewModel.isCreatingActivity
						? (viewModel.isEditingExistingActivity ? "Updating..." : "Creating...")
						: (viewModel.isEditingExistingActivity ? "Update Activity" : "Looks good to me!"),
					isEnabled: !viewModel.isCreatingActivity
				) {
					Task {
						let didSucceed =
							viewModel.isEditingExistingActivity
							? await viewModel.updateActivity()
							: await viewModel.createActivity()
						// On failure the error toast is already showing; stay here so the user can retry
						guard didSucceed else { return }
						await MainActor.run {
							onCreateActivity()
						}
					}
				}
				.padding(.bottom, 20)

				// Step indicators
				StepIndicatorView(currentStep: 3, totalSteps: 3)
					.padding(.bottom, 16)

				// Loading indicator
				if viewModel.isCreatingActivity {
					HStack {
						ProgressView()
							.progressViewStyle(CircularProgressViewStyle(tint: adaptiveTextColor))
							.scaleEffect(0.8)

						Text("Creating your activity...")
							.font(.onestMedium(size: 14))
							.foregroundColor(adaptiveLoadingTextColor)
					}
					.padding(.top, 16)
				}
			}
			// Pad only the content: the header already insets itself, like the other steps' headers
			.padding(.horizontal, screenEdgePadding())
		}
		.padding(.bottom, 80)  // Standard bottom padding
		.background(adaptiveBackgroundColor)
	}

	// MARK: - Header View
	private var headerView: some View {
		ActivityCreationCenteredTitleHeader(
			title: "Confirm",
			titleColor: adaptiveTextColor,
			onBack: onBack
		)
	}

	// MARK: - Activity Card View
	private var activityCardView: some View {
		VStack(spacing: 8) {
			// Activity icon
			ZStack {
				Circle()
					.fill(adaptiveCardBackgroundColor)
					.frame(width: 48, height: 48)

				Text(activityIcon)
					.font(.system(size: 32))
			}

			// Activity details
			VStack(spacing: 2) {
				Text(viewModel.selectedActivityType?.title ?? "Spawn")
					.font(.onestMedium(size: 24))
					.foregroundColor(adaptiveTextColor)

				Text("\(viewModel.selectedActivityType?.associatedFriends.count ?? 0) people")
					.font(.onestRegular(size: 18))
					.foregroundColor(adaptiveSecondaryTextColor)
			}
		}
		.padding(24)
		.frame(width: 150, height: 150)
		.background(adaptiveCardBackgroundColor)
		.overlay(
			RoundedRectangle(cornerRadius: 18)
				.stroke(Color(red: 0.95, green: 0.93, blue: 0.93), lineWidth: 1)  // "border"
				.shadow(color: Color.black.opacity(0.25), radius: 3, x: 0, y: -2)  // dark shadow top
				.clipShape(RoundedRectangle(cornerRadius: 18))
				.shadow(color: Color.white.opacity(0.7), radius: 4, x: 0, y: 4)  // light shadow bottom
				.clipShape(RoundedRectangle(cornerRadius: 18))
		)
		.cornerRadius(18)
	}

	// MARK: - Computed Properties

	/// Returns the appropriate icon for the activity, prioritizing the activity's own icon over the activity type icon
	private var activityIcon: String {
		// For editing existing activities, use the activity's own icon if available and not the default star
		if let activityIcon = viewModel.activity.icon, !activityIcon.isEmpty && activityIcon != "⭐️" {
			return activityIcon
		}

		// For new activities, prioritize the selected activity type's icon
		if let activityTypeIcon = viewModel.selectedActivityType?.icon, !activityTypeIcon.isEmpty {
			return activityTypeIcon
		}

		// Final fallback to default star emoji (should rarely be reached)
		return "⭐️"
	}

	/// "Place @ 8:30 PM", where the place and the time link back to their steps (same look as plain text).
	private var locationAndTimeText: AttributedString {
		var location = AttributedString(viewModel.selectedLocation?.name ?? "Location TBD")
		var time = AttributedString(formatTime(viewModel.selectedDate))
		if onEditLocation != nil { location.link = URL(string: "spawn-edit://location") }
		if onEditTime != nil { time.link = URL(string: "spawn-edit://time") }
		return location + AttributedString(" @\u{00A0}") + time
	}

	private func formatTime(_ date: Date) -> String {
		let formatter = DateFormatter()
		formatter.dateFormat = "h:mm\u{00A0}a"  // non-breaking space so "8:30 PM" never splits
		return formatter.string(from: date).uppercased()
	}
}

@available(iOS 17, *)
#Preview {
	@Previewable @ObservedObject var appCache = AppCache.shared

	ActivityPreConfirmationView(
		onCreateActivity: {
			print("Create activity tapped")
		},
		onBack: {
			print("Back tapped")
		}
	)
	.environmentObject(appCache)
}
