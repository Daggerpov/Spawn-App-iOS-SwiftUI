import Foundation
import SwiftUI

// MARK: - Deep Link Types
enum DeepLinkType: Equatable {
	case activity(UUID)
	case profile(UUID)
	case unknown
}

// MARK: - Deep Link Failure
/// Why a link couldn't be opened, with the wording shown to the user. Share-code links and UUID links
/// both report through this, so a deleted target and a bad connection read the same either way.
enum DeepLinkFailure: Equatable {
	enum Target: String {
		case activity
		case profile
	}

	/// The activity or profile was deleted, or the code doesn't exist.
	case unavailable(Target)
	/// Anything that could work on a retry: no connection, a timeout, a server error.
	case network

	var title: String {
		switch self {
		case .unavailable(let target): return "Unable to open \(target.rawValue)"
		case .network: return "Unable to open link"
		}
	}

	var message: String {
		switch self {
		case .unavailable(.activity): return "This activity was deleted or has ended"
		case .unavailable(.profile): return "This profile is no longer available"
		case .network: return "Couldn't open that link. Check your connection and try again."
		}
	}

	/// Maps an error from loading a linked activity or profile by id. Only "doesn't exist" answers (a 404, or the
	/// back-end's empty reply for a deleted activity) count as deleted; everything else is treated as retryable.
	static func from(_ error: Error, target: Target) -> DeepLinkFailure {
		if case DataServiceError.apiFailed(let underlying) = error {
			return from(underlying, target: target)
		}
		if let apiError = error as? APIError {
			switch apiError {
			case .invalidStatusCode(let statusCode) where statusCode == 404 || statusCode == 410:
				return .unavailable(target)
			case .failedJSONParsing, .invalidData, .validationError:
				return .unavailable(target)
			default:
				return .network
			}
		}
		return .network
	}
}

// MARK: - Deep Link Manager
@MainActor
final class DeepLinkManager: ObservableObject {
	static let shared = DeepLinkManager()

	@Published var pendingDeepLink: DeepLinkType?
	@Published var shouldShowActivity = false
	@Published var activityToShow: UUID?
	@Published var shouldShowProfile = false
	@Published var profileToShow: UUID?

	/// Hosts whose https links open in the app (both are in the app's associated domains).
	private static let universalLinkHosts: Set<String> = ["getspawn.com", "www.getspawn.com"]

	private static func isUniversalLink(_ url: URL) -> Bool {
		url.scheme == "https" && universalLinkHosts.contains((url.host ?? "").lowercased())
	}

	private init() {}

	// MARK: - URL Handling
	func handleURL(_ url: URL) {
		AppLog.debug("🔗 DeepLinkManager: Handling incoming URL: \(url.absoluteString)", category: "DeepLink")

		// Handle both custom URL schemes (spawn://) and Universal Links (https://)
		guard url.scheme == "spawn" || Self.isUniversalLink(url) else {
			AppLog.warning(
				"❌ DeepLinkManager: Invalid URL scheme or host: \(url.scheme ?? "nil")://\(url.host ?? "nil")",
				category: "DeepLink")
			return
		}

		failureBeforeSignIn = nil  // Only the latest link matters
		let deepLink = parseURL(url)
		processPendingDeepLink(deepLink)
	}

	// MARK: - URL Parsing
	private func parseURL(_ url: URL) -> DeepLinkType {
		let host = url.host ?? ""
		let pathComponents = url.pathComponents.filter { $0 != "/" }

		AppLog.debug(
			"🔗 DeepLinkManager: Parsing URL - Scheme: \(url.scheme ?? "nil"), Host: \(host), Path components: \(pathComponents)",
			category: "DeepLink"
		)

		// Handle Universal Links: https://getspawn.com/activity/{activityId} or https://getspawn.com/profile/{profileId}
		if Self.isUniversalLink(url) {
			return parseUniversalLink(pathComponents: pathComponents)
		}

		// Handle custom URL schemes: spawn://activity/{activityId} or spawn://profile/{profileId}
		if url.scheme == "spawn" {
			return parseCustomURLScheme(host: host, pathComponents: pathComponents)
		}

		AppLog.warning("❌ DeepLinkManager: Unknown URL format", category: "DeepLink")
		return .unknown
	}

	// MARK: - Universal Link Parsing
	private func parseUniversalLink(pathComponents: [String]) -> DeepLinkType {
		AppLog.debug(
			"🔗 DeepLinkManager: Parsing Universal Link with path components: \(pathComponents)", category: "DeepLink")

		// Universal Link format: https://getspawn.com/activity/{activityId} or https://getspawn.com/profile/{profileId}
		// Share code format: https://getspawn.com/activity/{shareCode} or https://getspawn.com/profile/{shareCode}

		guard pathComponents.count >= 2 else {
			AppLog.warning(
				"❌ DeepLinkManager: Invalid Universal Link - not enough path components", category: "DeepLink")
			return .unknown
		}

		// /a/{code} and /p/{code} are short forms of /activity/{code} and /profile/{code} (see the AASA file).
		let type: String
		switch pathComponents[0] {
		case "a": type = "activity"
		case "p": type = "profile"
		default: type = pathComponents[0]
		}
		let identifier = pathComponents[1]

		if type == "activity" {
			// Check if it's a UUID (legacy format) or share code (new format)
			if let activityId = UUID(uuidString: identifier) {
				return .activity(activityId)
			} else {
				// New share code format: https://getspawn.com/activity/{shareCode}
				AppLog.debug("🔗 DeepLinkManager: Detected activity share code: \(identifier)", category: "DeepLink")
				resolveActivityShareCode(shareCode: identifier)
				return .unknown  // Return unknown for now, will be handled by resolution
			}
		} else if type == "profile" {
			// Check if it's a UUID (legacy format) or share code (new format)
			if let profileId = UUID(uuidString: identifier) {
				return .profile(profileId)
			} else {
				// New share code format: https://getspawn.com/profile/{shareCode}
				AppLog.debug("🔗 DeepLinkManager: Detected profile share code: \(identifier)", category: "DeepLink")
				resolveProfileShareCode(shareCode: identifier)
				return .unknown  // Return unknown for now, will be handled by resolution
			}
		} else {
			AppLog.warning("❌ DeepLinkManager: Unknown Universal Link type: \(type)", category: "DeepLink")
		}

		return .unknown
	}

	private func parseCustomURLScheme(host: String, pathComponents: [String]) -> DeepLinkType {
		AppLog.debug(
			"🔗 DeepLinkManager: Parsing custom URL scheme with host: \(host), path components: \(pathComponents)",
			category: "DeepLink")

		// spawn://activity/{id or share code} and spawn://profile/{id or share code} (getspawn.com's
		// "Open in Spawn" button sends share codes), or the path form spawn://<anything>/activity/{id}.
		// Both resolve exactly like the matching https://getspawn.com link.
		let linkTypes: Set<String> = ["activity", "profile", "a", "p"]
		let components = linkTypes.contains(host) ? [host] + pathComponents : pathComponents
		return parseUniversalLink(pathComponents: components)
	}

	// MARK: - Deep Link Processing
	private func processPendingDeepLink(_ deepLink: DeepLinkType) {
		switch deepLink {
		case .activity(let activityId):
			AppLog.debug("🎯 DeepLinkManager: Processing activity deep link: \(activityId)", category: "DeepLink")
			pendingDeepLink = deepLink
			activityToShow = activityId
			shouldShowActivity = true

			// Check if user is authenticated to determine behavior
			handleActivityDeepLink(activityId)

			// Post notification for other parts of the app to listen to
			NotificationCenter.default.post(
				name: .deepLinkActivityReceived,
				object: nil,
				userInfo: ["activityId": activityId]
			)

		case .profile(let profileId):
			AppLog.debug("🎯 DeepLinkManager: Processing profile deep link: \(profileId)", category: "DeepLink")
			pendingDeepLink = deepLink
			profileToShow = profileId
			shouldShowProfile = true

			// Check if user is authenticated to determine behavior
			handleProfileDeepLink(profileId)

			// Post notification for other parts of the app to listen to
			NotificationCenter.default.post(
				name: .deepLinkProfileReceived,
				object: nil,
				userInfo: ["profileId": profileId]
			)

		case .unknown:
			AppLog.warning("❌ DeepLinkManager: Unknown deep link type, ignoring", category: "DeepLink")
			pendingDeepLink = nil
			activityToShow = nil
			shouldShowActivity = false
			profileToShow = nil
			shouldShowProfile = false
		}
	}

	// MARK: - Deep Link Handlers

	private func handleActivityDeepLink(_ activityId: UUID) {
		// If user has the app and is authenticated, open activity in-app
		if UserAuthViewModel.shared.isLoggedIn {
			AppLog.debug("🎯 DeepLinkManager: User authenticated - opening activity in-app", category: "DeepLink")
			// The activity will be opened by the ContentView listening to notifications
			// The deep link will register the user as invited to this activity
			// and show the activity popup in the UI
		} else {
			AppLog.debug(
				"🎯 DeepLinkManager: User not authenticated - will show activity invite page", category: "DeepLink")
			// If not authenticated, the app will show the activity invite page
			// where users can see activity details and join/install the app
		}
	}

	private func handleProfileDeepLink(_ profileId: UUID) {
		// If user has the app and is authenticated, open profile in Friends page
		if UserAuthViewModel.shared.isLoggedIn {
			AppLog.debug(
				"🎯 DeepLinkManager: User authenticated - opening profile in Friends page", category: "DeepLink")
			// The profile will be opened in the Friends tab by ContentView
		} else {
			AppLog.debug(
				"🎯 DeepLinkManager: User not authenticated - will show profile invite page", category: "DeepLink")
			// If not authenticated, show a profile preview/invite page
		}
	}

	// MARK: - Share Code Resolution
	private func resolveActivityShareCode(shareCode: String) {
		resolveShareCode(shareCode, target: .activity)
	}

	private func resolveProfileShareCode(shareCode: String) {
		resolveShareCode(shareCode, target: .profile)
	}

	/// Looks a share code up on the public share endpoint (which also accepts a raw UUID), then opens the link
	/// like a UUID link. A deleted or unknown target, or a failed request, shows a message instead of nothing.
	private func resolveShareCode(_ shareCode: String, target: DeepLinkFailure.Target) {
		AppLog.debug("🔗 DeepLinkManager: Resolving \(target.rawValue) share code: \(shareCode)", category: "DeepLink")

		let urlString = "\(ServiceConstants.URLs.apiBase)share/\(target.rawValue)/\(shareCode)"
		guard let url = URL(string: urlString) else {
			AppLog.warning(
				"❌ DeepLinkManager: Invalid URL for \(target.rawValue) share code: \(shareCode)", category: "DeepLink")
			showFailure(.unavailable(target))
			return
		}

		var request = URLRequest(url: url)
		request.httpMethod = "GET"
		request.setValue("application/json", forHTTPHeaderField: "Content-Type")

		Task { [weak self] in
			do {
				let (data, response) = try await URLSession.shared.data(for: request)
				let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
				guard statusCode == 200 else {
					AppLog.warning(
						"❌ DeepLinkManager: \(target.rawValue) share code \(shareCode) returned HTTP \(statusCode)",
						category: "DeepLink")
					// 404 (deleted or unknown code) and 400 (malformed code) can't be fixed by retrying.
					self?.showFailure(statusCode == 404 || statusCode == 400 ? .unavailable(target) : .network)
					return
				}
				guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
					let idString = json["id"] as? String,
					let id = UUID(uuidString: idString)
				else {
					AppLog.warning(
						"❌ DeepLinkManager: Failed to resolve \(target.rawValue) share code: \(shareCode)",
						category: "DeepLink")
					self?.showFailure(.unavailable(target))
					return
				}
				self?.processPendingDeepLink(target == .activity ? .activity(id) : .profile(id))
			} catch {
				AppLog.warning(
					"❌ DeepLinkManager: Network error resolving \(target.rawValue) share code: \(error)",
					category: "DeepLink")
				self?.showFailure(.network)
			}
		}
	}

	/// A failure from a link opened while signed out, when there's no banner overlay to show it yet.
	private var failureBeforeSignIn: DeepLinkFailure?

	/// Called once ContentView (and its banner overlay) is on screen.
	func showFailureFromBeforeSignIn() {
		guard let failure = failureBeforeSignIn else { return }
		failureBeforeSignIn = nil
		showFailure(failure)
	}

	/// Tells the user a link couldn't be opened (shown by the in-app banner overlay in ContentView).
	func showFailure(_ failure: DeepLinkFailure) {
		guard UserAuthViewModel.shared.isLoggedIn else {
			failureBeforeSignIn = failure
			return
		}
		InAppNotificationManager.shared.showNotification(
			title: failure.title,
			message: failure.message,
			type: .error
		)
	}

	// MARK: - State Management
	func clearPendingDeepLink() {
		AppLog.debug("🔗 DeepLinkManager: Clearing pending deep link", category: "DeepLink")
		pendingDeepLink = nil
		activityToShow = nil
		shouldShowActivity = false
		profileToShow = nil
		shouldShowProfile = false
	}

	func hasPendingDeepLink() -> Bool {
		return pendingDeepLink != nil
	}
}

// MARK: - Notification Names
extension Notification.Name {
	static let deepLinkActivityReceived = Notification.Name("deepLinkActivityReceived")
	static let deepLinkProfileReceived = Notification.Name("deepLinkProfileReceived")
}
