//
//  FeedbackHistoryService.swift
//  Spawn-App-iOS-SwiftUI
//
//  Loads the signed-in user's own feedback (`GET feedback/mine`).
//

import Foundation

protocol FeedbackHistoryFetching: Sendable {
	func fetchMine() async throws -> [MyFeedbackDTO]
}

struct FeedbackHistoryService: FeedbackHistoryFetching {
	private let apiService: IAPIService

	init(apiService: IAPIService = MockAPIService.isMocking ? MockAPIService() : APIService()) {
		self.apiService = apiService
	}

	func fetchMine() async throws -> [MyFeedbackDTO] {
		guard let url = URL(string: APIService.baseURL + "feedback/mine") else {
			throw DataServiceError.invalidURL
		}
		let items: [MyFeedbackDTO] = try await apiService.fetchData(from: url, parameters: nil)
		// The server sends newest first; sort anyway so the list never depends on that.
		return items.sorted { $0.submittedAt > $1.submittedAt }
	}
}

#if DEBUG
	/// Canned list for previews and the `-spawnMockFeedback` launch argument (screenshots without the endpoint).
	struct MockFeedbackHistoryService: FeedbackHistoryFetching {
		var items: [MyFeedbackDTO] = MyFeedbackDTO.samples
		func fetchMine() async throws -> [MyFeedbackDTO] { items }
	}
#endif
