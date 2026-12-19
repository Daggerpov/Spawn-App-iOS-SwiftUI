import XCTest

@testable import Spawn_App_iOS_SwiftUI

/// Tapping an activity-invite push whose activity can't be loaded shows a friendly message, never a raw error.
final class NotificationTapFailureTests: XCTestCase {
	private func wrapped(_ error: APIError) -> Error { DataServiceError.apiFailed(error) }

	func testMissingActivityIsSaidToBeDeletedOrEnded() {
		for status in [404, 410] {
			let failure = DeepLinkFailure.from(wrapped(.invalidStatusCode(statusCode: status)), target: .activity)
			XCTAssertEqual(failure, .unavailable(.activity))
			XCTAssertEqual(failure.message, "This activity was deleted or has ended")
		}
	}

	func testEmptyOrUnreadableReplyCountsAsUnavailable() {
		XCTAssertEqual(DeepLinkFailure.from(wrapped(.invalidData), target: .activity), .unavailable(.activity))
		let url = URL(string: "https://example.com")!
		XCTAssertEqual(
			DeepLinkFailure.from(wrapped(.failedJSONParsing(url: url)), target: .activity), .unavailable(.activity))
	}

	func testServerErrorsAndOfflineGetTheRetryMessage() {
		for status in [401, 500, 502, 503] {
			XCTAssertEqual(
				DeepLinkFailure.from(wrapped(.invalidStatusCode(statusCode: status)), target: .activity), .network)
		}
		XCTAssertEqual(DeepLinkFailure.from(URLError(.notConnectedToInternet), target: .activity), .network)
		// The friendly copy, not the decoder or HTTP status text
		XCTAssertFalse(DeepLinkFailure.network.message.contains("500"))
		XCTAssertFalse(DeepLinkFailure.network.message.lowercased().contains("decod"))
	}
}
