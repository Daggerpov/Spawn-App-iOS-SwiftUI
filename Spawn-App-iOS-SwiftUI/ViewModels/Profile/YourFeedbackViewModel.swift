//
//  YourFeedbackViewModel.swift
//  Spawn-App-iOS-SwiftUI
//

import Foundation
import SwiftUI

@Observable
@MainActor
final class YourFeedbackViewModel {
	enum Phase: Equatable {
		case loading
		case loaded
		case failed(String)
	}

	private(set) var items: [MyFeedbackDTO] = []
	private(set) var phase: Phase = .loading

	private let service: FeedbackHistoryFetching

	init(service: FeedbackHistoryFetching? = nil) {
		#if DEBUG
			if service == nil, ProcessInfo.processInfo.arguments.contains("-spawnMockFeedback") {
				self.service = MockFeedbackHistoryService()
				return
			}
		#endif
		self.service = service ?? FeedbackHistoryService()
	}

	var isEmpty: Bool { phase == .loaded && items.isEmpty }

	/// First load (shows the spinner only when there is nothing on screen yet).
	func load() async {
		if items.isEmpty { phase = .loading }
		await fetch()
	}

	/// Pull to refresh: keeps the current rows on screen while it runs.
	func refresh() async {
		await fetch()
	}

	private func fetch() async {
		do {
			items = try await service.fetchMine()
			phase = .loaded
		} catch {
			if APIError.isCancellation(error) { return }
			// Keep any rows we already have; only show the error state when there is nothing else to show.
			if items.isEmpty {
				phase = .failed(Self.message(for: error))
			}
		}
	}

	static func message(for error: Error) -> String {
		if let apiError = error as? APIError, case .invalidStatusCode(let code) = apiError, code == 404 {
			return "Your feedback isn't available yet. Please try again in a little while."
		}
		return "We couldn't load your feedback. Check your connection and try again."
	}
}
