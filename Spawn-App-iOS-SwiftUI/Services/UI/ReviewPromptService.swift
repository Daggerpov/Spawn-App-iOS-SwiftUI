//
//  ReviewPromptService.swift
//  Spawn-App-iOS-SwiftUI
//

import StoreKit
import SwiftUI

/// Asks for an App Store rating after a happy moment: right after the user joins or creates
/// their 3rd activity in total, and again after their 10th. Prompts at most once per app version.
/// Call `recordActivityJoinedOrCreated()` only from the success paths of join and create.
enum ReviewPromptService {
	static let countKey = "reviewPromptActivityCount"
	static let lastPromptedVersionKey = "reviewPromptLastPromptedVersion"
	static let promptCounts: Set<Int> = [3, 10]

	/// Posted when the host view should call StoreKit's `requestReview`.
	static let promptDue = Notification.Name("ReviewPromptDue")

	static func recordActivityJoinedOrCreated(
		defaults: UserDefaults = .standard,
		appVersion: String = currentAppVersion
	) {
		let count = defaults.integer(forKey: countKey) + 1
		defaults.set(count, forKey: countKey)

		guard promptCounts.contains(count),
			defaults.string(forKey: lastPromptedVersionKey) != appVersion
		else { return }

		defaults.set(appVersion, forKey: lastPromptedVersionKey)
		NotificationCenter.default.post(name: promptDue, object: nil)
	}

	static var currentAppVersion: String {
		Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
	}
}

private struct ReviewPromptHost: ViewModifier {
	@Environment(\.requestReview) private var requestReview

	func body(content: Content) -> some View {
		content.onReceive(NotificationCenter.default.publisher(for: ReviewPromptService.promptDue)) { _ in
			// Never during the onboarding tutorial
			guard !TutorialViewModel.shared.tutorialState.shouldRestrictNavigation else { return }
			// Let the success toast and any dismiss animation settle first
			Task { @MainActor in
				try? await Task.sleep(nanoseconds: 1_000_000_000)
				requestReview()
			}
		}
	}
}

extension View {
	/// Attach once, on the signed-in app's root view.
	func reviewPromptHost() -> some View {
		modifier(ReviewPromptHost())
	}
}
