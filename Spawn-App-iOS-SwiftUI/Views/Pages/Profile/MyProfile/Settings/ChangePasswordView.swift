//
//  ChangePasswordView.swift
//  Spawn-App-iOS-SwiftUI
//
//  Created by Daniel Agapov on 5/5/25.
//

import SwiftUI

struct ChangePasswordView: View {
	@Environment(\.presentationMode) var presentationMode
	@State private var currentPassword = ""
	@State private var newPassword = ""
	@State private var confirmPassword = ""
	@ObservedObject var userAuth = UserAuthViewModel.shared

	// Show/hide password toggles
	@State private var showCurrentPassword = false
	@State private var showNewPassword = false
	@State private var showConfirmPassword = false

	var body: some View {
		VStack(spacing: 0) {
			// Header
			HStack {
				UnifiedBackButton {
					presentationMode.wrappedValue.dismiss()
				}

				Spacer()

				Text("Change Password")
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

			VStack(spacing: 24) {
				// Current Password field with toggle
				HStack {
					Group {
						if showCurrentPassword {
							TextField("Current Password", text: $currentPassword)
						} else {
							SecureField("Current Password", text: $currentPassword)
						}
					}
					.padding()
					.foregroundColor(universalAccentColor)
					.font(.subheadline)

					Button(action: {
						showCurrentPassword.toggle()
					}) {
						Image(systemName: showCurrentPassword ? "eye.slash" : "eye")
							.foregroundColor(universalAccentColor)
					}
					.padding(.trailing)
				}
				.cornerRadius(10)
				.overlay(
					RoundedRectangle(
						cornerRadius: universalNewRectangleCornerRadius
					)
					.stroke(universalAccentColor, lineWidth: 1)
				)

				// New Password field with toggle
				HStack {
					Group {
						if showNewPassword {
							TextField("New Password", text: $newPassword)
						} else {
							SecureField("New Password", text: $newPassword)
						}
					}
					.padding()
					.foregroundColor(universalAccentColor)
					.font(.subheadline)

					Button(action: {
						showNewPassword.toggle()
					}) {
						Image(systemName: showNewPassword ? "eye.slash" : "eye")
							.foregroundColor(universalAccentColor)
					}
					.padding(.trailing)
				}
				.cornerRadius(10)
				.overlay(
					RoundedRectangle(
						cornerRadius: universalNewRectangleCornerRadius
					)
					.stroke(universalAccentColor, lineWidth: 1)
				)

				// Confirm Password field with toggle
				HStack {
					Group {
						if showConfirmPassword {
							TextField("Confirm New Password", text: $confirmPassword)
						} else {
							SecureField("Confirm New Password", text: $confirmPassword)
						}
					}
					.padding()
					.foregroundColor(universalAccentColor)
					.font(.subheadline)

					Button(action: {
						showConfirmPassword.toggle()
					}) {
						Image(systemName: showConfirmPassword ? "eye.slash" : "eye")
							.foregroundColor(universalAccentColor)
					}
					.padding(.trailing)
				}
				.cornerRadius(10)
				.overlay(
					RoundedRectangle(
						cornerRadius: universalNewRectangleCornerRadius
					)
					.stroke(universalAccentColor, lineWidth: 1)
				)

				Button(action: {
					if newPassword.isEmpty || confirmPassword.isEmpty || currentPassword.isEmpty {
						InAppNotificationService.shared.showErrorMessage(
							"Please fill in all fields",
							title: "Missing Fields"
						)
						return
					}

					if newPassword != confirmPassword {
						InAppNotificationService.shared.showErrorMessage(
							"New passwords don't match",
							title: "Password Mismatch"
						)
						return
					}

					Task {
						do {
							try await userAuth.changePassword(
								currentPassword: currentPassword, newPassword: newPassword)
							await MainActor.run {
								InAppNotificationService.shared.showSuccess(.passwordChanged)
								presentationMode.wrappedValue.dismiss()
							}
						} catch {
							InAppNotificationService.shared.showErrorMessage(
								"Failed to change password: \(error.localizedDescription)",
								title: "Error"
							)
						}
					}
				}) {
					Text("Update Password")
						.foregroundColor(.white)
						.frame(maxWidth: .infinity)
						.padding()
						.background(universalSecondaryColor)
						.cornerRadius(10)
				}
			}
			.padding()

			Spacer()
		}
		.background(universalBackgroundColor)
		.navigationBarHidden(true)
	}
}

@available(iOS 17.0, *)
#Preview {
	ChangePasswordView()
}
