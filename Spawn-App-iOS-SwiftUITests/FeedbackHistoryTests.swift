import XCTest

@testable import Spawn_App_iOS_SwiftUI

final class FeedbackHistoryTests: XCTestCase {
	private func decode(_ json: String) throws -> [MyFeedbackDTO] {
		try APIService.makeDecoder().decode([MyFeedbackDTO].self, from: Data(json.utf8))
	}

	// MARK: - Decoding the contract shape

	func testDecodesContractShape() throws {
		let json = """
			[
			  {"id": "11111111-1111-1111-1111-111111111111", "type": "BUG", "message": "Crash on launch",
			   "status": "RESOLVED", "resolutionComment": "Fixed in 2.18", "imageUrl": "https://example.com/a.jpg",
			   "submittedAt": "2026-12-10T15:30:00.123Z", "resolvedAt": "2026-12-12T09:00:00Z"},
			  {"id": "22222222-2222-2222-2222-222222222222", "type": "FEATURE_REQUEST", "message": "Dark mode",
			   "status": "IN_PROGRESS", "resolutionComment": null, "imageUrl": null,
			   "submittedAt": "2026-12-11T10:00:00Z", "resolvedAt": null},
			  {"id": "33333333-3333-3333-3333-333333333333", "type": "GENERAL_FEEDBACK", "message": "Nice",
			   "status": "PENDING", "submittedAt": "2026-12-12T10:00:00Z"}
			]
			"""
		let items = try decode(json)
		XCTAssertEqual(items.count, 3)
		XCTAssertEqual(items[0].type, .BUG)
		XCTAssertEqual(items[0].status, .resolved)
		XCTAssertEqual(items[0].imageURL?.absoluteString, "https://example.com/a.jpg")
		XCTAssertNotNil(items[0].resolvedAt)
		XCTAssertEqual(items[1].status, .inProgress)
		XCTAssertNil(items[1].imageURL)
		XCTAssertEqual(items[2].status, .pending)
		XCTAssertNil(items[2].resolutionComment)
	}

	func testUnknownTypeAndStatusDoNotBreakTheList() throws {
		let json = """
			[{"id": "11111111-1111-1111-1111-111111111111", "type": "SOMETHING_NEW", "message": "x",
			  "status": "ARCHIVED", "submittedAt": "2026-12-10T15:30:00Z"}]
			"""
		let items = try decode(json)
		XCTAssertEqual(items.first?.type, .GENERAL_FEEDBACK)
		XCTAssertEqual(items.first?.status, .pending)
	}

	func testStatusAndTypeLabels() {
		XCTAssertEqual(FeedbackStatus.pending.label, "Received")
		XCTAssertEqual(FeedbackStatus.inProgress.label, "In progress")
		XCTAssertEqual(FeedbackStatus.resolved.label, "Resolved")
		XCTAssertEqual(FeedbackType.BUG.listLabel, "Bug")
		XCTAssertEqual(FeedbackType.FEATURE_REQUEST.listLabel, "Feature request")
		XCTAssertEqual(FeedbackType.GENERAL_FEEDBACK.listLabel, "Feedback")
	}

	// MARK: - Resolution notes

	func testNoteOnlyShownForResolvedItems() {
		let pending = MyFeedbackDTO(
			type: .BUG, message: "m", status: .pending, resolutionComment: "Should not show", submittedAt: Date())
		let resolved = MyFeedbackDTO(
			type: .BUG, message: "m", status: .resolved, resolutionComment: "Fixed", submittedAt: Date())
		XCTAssertNil(pending.displayNote)
		XCTAssertEqual(resolved.displayNote, "Fixed")
	}

	func testSanitizerRemovesLinks() {
		XCTAssertEqual(
			FeedbackNoteSanitizer.sanitize("Fixed the map (https://github.com/x/y/pull/12)."), "Fixed the map.")
		XCTAssertEqual(
			FeedbackNoteSanitizer.sanitize("Shipped in 2.18: https://github.com/x/y/pull/12"), "Shipped in 2.18")
		XCTAssertEqual(FeedbackNoteSanitizer.sanitize("Done ( ) ok"), "Done ok")
		XCTAssertEqual(FeedbackNoteSanitizer.sanitize("  Two   spaces\n here "), "Two spaces here")
	}

	func testSanitizerReturnsNilWhenNothingIsLeft() {
		XCTAssertNil(FeedbackNoteSanitizer.sanitize(nil))
		XCTAssertNil(FeedbackNoteSanitizer.sanitize("   "))
		XCTAssertNil(FeedbackNoteSanitizer.sanitize("(https://github.com/x/y/pull/12)"))
		XCTAssertNil(FeedbackNoteSanitizer.sanitize("https://github.com/x/y/pull/12"))
	}

	// MARK: - View model

	private struct StubService: FeedbackHistoryFetching {
		let result: Result<[MyFeedbackDTO], Error>
		func fetchMine() async throws -> [MyFeedbackDTO] { try result.get() }
	}

	/// Fails after the first success, like a connection dropping on pull to refresh.
	private final class FlakyService: FeedbackHistoryFetching, @unchecked Sendable {
		var shouldFail = false
		let items: [MyFeedbackDTO]
		init(items: [MyFeedbackDTO]) { self.items = items }
		func fetchMine() async throws -> [MyFeedbackDTO] {
			if shouldFail { throw URLError(.notConnectedToInternet) }
			return items
		}
	}

	@MainActor
	func testViewModelLoadsItems() async {
		let item = MyFeedbackDTO(type: .BUG, message: "m", status: .pending, submittedAt: Date())
		let viewModel = YourFeedbackViewModel(service: StubService(result: .success([item])))
		XCTAssertEqual(viewModel.phase, .loading)
		await viewModel.load()
		XCTAssertEqual(viewModel.phase, .loaded)
		XCTAssertEqual(viewModel.items, [item])
		XCTAssertFalse(viewModel.isEmpty)
	}

	@MainActor
	func testViewModelEmptyState() async {
		let viewModel = YourFeedbackViewModel(service: StubService(result: .success([])))
		await viewModel.load()
		XCTAssertTrue(viewModel.isEmpty)
	}

	@MainActor
	func testViewModelErrorState() async {
		let viewModel = YourFeedbackViewModel(service: StubService(result: .failure(URLError(.notConnectedToInternet))))
		await viewModel.load()
		guard case .failed = viewModel.phase else { return XCTFail("expected failed, got \(viewModel.phase)") }
		XCTAssertTrue(viewModel.items.isEmpty)
	}

	@MainActor
	func testFailedRefreshKeepsRowsOnScreen() async {
		let item = MyFeedbackDTO(type: .BUG, message: "m", status: .pending, submittedAt: Date())
		let service = FlakyService(items: [item])
		let viewModel = YourFeedbackViewModel(service: service)
		await viewModel.load()
		service.shouldFail = true
		await viewModel.refresh()
		XCTAssertEqual(viewModel.phase, .loaded)
		XCTAssertEqual(viewModel.items, [item])
	}

	// MARK: - Push routing and registration

	func testPushTypeMapsToFeedbackResolved() {
		XCTAssertEqual(NotificationType(pushValue: "feedback_resolved"), .feedbackResolved)
		XCTAssertEqual(NotificationType(pushValue: "activity_invite"), .activityInvite)
	}

	@MainActor
	func testTappingFeedbackPushQueuesYourFeedback() {
		let service = NotificationService(mockAPIService: MockAPIService())
		XCTAssertNil(service.pendingFeedbackNotification)
		service.handleNotificationResponse(["type": "feedback_resolved", "feedbackId": UUID().uuidString])
		let pending = service.pendingFeedbackNotification
		XCTAssertNotNil(pending)
		service.completeFeedbackNotification(pending!)
		XCTAssertNil(service.pendingFeedbackNotification)
	}

	@MainActor
	func testFeedbackPushReplacesQueuedActivityTap() {
		let service = NotificationService(mockAPIService: MockAPIService())
		service.handleNotificationResponse(["type": "activity_invite", "activityId": UUID().uuidString])
		XCTAssertNotNil(service.pendingActivityNotification)
		service.handleNotificationResponse(["type": "feedback_resolved"])
		XCTAssertNil(service.pendingActivityNotification)
		XCTAssertNotNil(service.pendingFeedbackNotification)
	}

	func testDeviceTokenReportsFeedbackHistoryFeature() throws {
		let dto = DeviceTokenDTO(token: "abc", deviceType: "IOS", userId: UUID())
		let object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(dto)) as? [String: Any]
		XCTAssertEqual(object?["features"] as? [String], ["feedback_history"])
		XCTAssertEqual(object?["deviceType"] as? String, "IOS")
	}
}
