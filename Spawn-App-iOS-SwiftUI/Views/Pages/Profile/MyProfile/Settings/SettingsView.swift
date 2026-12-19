import StoreKit
import SwiftUI

struct SettingsView: View {
	@Environment(\.presentationMode) var presentationMode
	@Environment(\.requestReview) private var requestReview
	@ObservedObject var userAuth = UserAuthViewModel.shared

	@State private var showRatingPrompt = false
	/// Rating picked in the prompt; acted on once the sheet has finished dismissing.
	@State private var pendingRating: Int?
	@State private var navigateToFeedback = false

	/// Extra scroll padding below the last row so it clears the floating tab bar (layout only reserves
	/// 92pt; the overlaid pill sits higher). Matches the 100pt bottom padding used by My Profile.
	private static let tabBarScrollClearance: CGFloat = 100

	var body: some View {
		VStack(spacing: 0) {
			// Header
			HStack {
				UnifiedBackButton {
					presentationMode.wrappedValue.dismiss()
				}

				Spacer()

				Text("Settings & Preferences")
					.font(.onestSemiBold(size: 20))
					.foregroundColor(universalAccentColor)

				Spacer()

				// Invisible chevron to balance the back button
				Image(systemName: "chevron.left")
					.font(.system(size: 20, weight: .semibold))
					.foregroundColor(.clear)
			}
			.padding(.horizontal, 25)
			.padding(.vertical, 12)

			// Settings sections — `maxHeight: .infinity` is required so the scroll view is
			// bounded by the screen; otherwise it sizes to content height, clips, and does not scroll.
			ScrollView {
				VStack(spacing: 24) {
					// Account Settings
					SettingsSection(title: "Account Settings") {
						NavigationLink(destination: AccountSettingsView()) {
							HStack {
								Image(systemName: "person.circle")
									.font(.system(size: 18))
									.foregroundColor(universalAccentColor)
									.frame(width: 24, height: 24)

								Text("Account")
									.font(.body)
									.foregroundColor(universalAccentColor)

								Spacer()

								Image(systemName: "chevron.right")
									.font(.system(size: 14))
									.foregroundColor(.gray)
							}
							.padding(.horizontal)
							.frame(height: 44)
						}
					}

					// Appearance
					SettingsSection(title: "Appearance") {
						NavigationLink(destination: AppearanceSettingsView()) {
							HStack {
								Image(systemName: "paintpalette")
									.font(.system(size: 18))
									.foregroundColor(universalAccentColor)
									.frame(width: 24, height: 24)

								Text("Color Scheme")
									.font(.body)
									.foregroundColor(universalAccentColor)

								Spacer()

								Image(systemName: "chevron.right")
									.font(.system(size: 14))
									.foregroundColor(.gray)
							}
							.padding(.horizontal)
							.frame(height: 44)
						}

						#if DEBUG
							// Debug options can be added here
						#endif
					}

					// Notifications
					SettingsSection(title: "Notifications") {
						NavigationLink(destination: NotificationSettingsView()) {
							HStack {
								Image(systemName: "bell")
									.font(.system(size: 18))
									.foregroundColor(universalAccentColor)
									.frame(width: 24, height: 24)

								Text("Push Notifications")
									.font(.body)
									.foregroundColor(universalAccentColor)

								Spacer()

								Image(systemName: "chevron.right")
									.font(.system(size: 14))
									.foregroundColor(.gray)
							}
							.padding(.horizontal)
							.frame(height: 44)
						}
					}

					// Privacy & Safety
					SettingsSection(title: "Privacy & Safety") {
						NavigationLink(destination: BlockedUsersView()) {
							HStack {
								Image(systemName: "person.slash")
									.font(.system(size: 18))
									.foregroundColor(universalAccentColor)
									.frame(width: 24, height: 24)

								Text("Blocked Users")
									.font(.body)
									.foregroundColor(universalAccentColor)

								Spacer()

								Image(systemName: "chevron.right")
									.font(.system(size: 14))
									.foregroundColor(.gray)
							}
							.padding(.horizontal)
							.frame(height: 44)
						}

						NavigationLink(destination: MyReportsView()) {
							HStack {
								Image(systemName: "exclamationmark.triangle")
									.font(.system(size: 18))
									.foregroundColor(universalAccentColor)
									.frame(width: 24, height: 24)

								Text("My Reports")
									.font(.body)
									.foregroundColor(universalAccentColor)

								Spacer()

								Image(systemName: "chevron.right")
									.font(.system(size: 14))
									.foregroundColor(.gray)
							}
							.padding(.horizontal)
							.frame(height: 44)
						}
					}

					// Contact Us
					SettingsSection(title: "Contact Us") {
						if let userId = userAuth.spawnUser?.id, let email = userAuth.spawnUser?.email {
							NavigationLink(destination: FeedbackView(userId: userId, email: email)) {
								HStack {
									Image(systemName: "message")
										.font(.system(size: 18))
										.foregroundColor(universalAccentColor)
										.frame(width: 24, height: 24)

									Text("Send us feedback")
										.font(.body)
										.foregroundColor(universalAccentColor)

									Spacer()

									Image(systemName: "chevron.right")
										.font(.system(size: 14))
										.foregroundColor(.gray)
								}
								.padding(.horizontal)
								.frame(height: 44)
							}
						} else {
							SettingsRow(icon: "message", title: "Send us feedback", showDisclosure: true) {
								// Fallback if user data not available
							}
						}

						NavigationLink(destination: YourFeedbackView()) {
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
						}

						SettingsRow(icon: "star", title: "Rate Spawn", showDisclosure: false) {
							pendingRating = nil
							showRatingPrompt = true
						}
					}

					// Legal
					SettingsSection(title: "Legal") {
						NavigationLink(destination: TermsAndConditionsView()) {
							HStack {
								Image(systemName: "doc.text")
									.font(.system(size: 18))
									.foregroundColor(universalAccentColor)
									.frame(width: 24, height: 24)

								Text("Terms and Conditions")
									.font(.body)
									.foregroundColor(universalAccentColor)

								Spacer()

								Image(systemName: "chevron.right")
									.font(.system(size: 14))
									.foregroundColor(.gray)
							}
							.padding(.horizontal)
							.frame(height: 44)
						}

						NavigationLink(destination: PrivacyPolicyPlaceholderView()) {
							HStack {
								Image(systemName: "hand.raised")
									.font(.system(size: 18))
									.foregroundColor(universalAccentColor)
									.frame(width: 24, height: 24)

								Text("Privacy Policy")
									.font(.body)
									.foregroundColor(universalAccentColor)

								Spacer()

								Image(systemName: "chevron.right")
									.font(.system(size: 14))
									.foregroundColor(.gray)
							}
							.padding(.horizontal)
							.frame(height: 44)
						}
					}

					// Socials
					SettingsSection(title: "Socials") {
						SettingsRow(
							icon: "instagram", isSystemIcon: false, title: "Instagram", showDisclosure: true,
							externalLink: true
						) {
							if let url = URL(string: "https://instagram.com/spawnapp") {
								UIApplication.shared.open(url)
							}
						}
					}

				}
				.padding(.horizontal)
				.padding(.top, 12)
				.padding(.bottom, Self.tabBarScrollClearance)
			}
			.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
		}
		.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
		.background(universalBackgroundColor)
		.navigationBarHidden(true)
		.sheet(isPresented: $showRatingPrompt, onDismiss: handleRatingPromptDismissed) {
			RateSpawnSheet(
				onRate: { rating in
					pendingRating = rating
					showRatingPrompt = false
				},
				onDismiss: {
					showRatingPrompt = false
				}
			)
		}
		.navigationDestination(isPresented: $navigateToFeedback) {
			FeedbackView(userId: userAuth.spawnUser?.id, email: userAuth.spawnUser?.email)
		}
		.alert(item: $userAuth.activeAlert) { alertType in
			switch alertType {
			case .deleteConfirmation:
				return Alert(
					title: Text("Delete Account"),
					message: Text(
						"Are you sure you want to delete your account? This action cannot be undone."
					),
					primaryButton: .destructive(Text("Delete")) {
						Task {
							await userAuth.deleteAccount()
						}
					},
					secondaryButton: .cancel()
				)
			case .deleteSuccess:
				return Alert(
					title: Text("Account Deleted"),
					message: Text(
						"Your account has been successfully deleted."
					),
					dismissButton: .default(Text("OK")) {
						userAuth.signOut()
					}
				)
			case .deleteError:
				return Alert(
					title: Text("Error"),
					message: Text(
						"Failed to delete your account. Please try again later."
					),
					dismissButton: .default(Text("OK"))
				)
			}
		}
	}

	/// 4-5 stars ask for an App Store review; 1-3 stars go to the feedback form.
	private func handleRatingPromptDismissed() {
		guard let rating = pendingRating else { return }
		pendingRating = nil
		if rating >= 4 {
			requestReview()
		} else {
			navigateToFeedback = true
		}
	}
}

// MARK: - Supporting Components
// All supporting view structs have been moved to separate files in SettingsView/
// - SettingsSection.swift
// - SettingsRow.swift

@available(iOS 17, *)
#Preview {
	SettingsView()
}
