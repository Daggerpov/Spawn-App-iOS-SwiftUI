//
//  FriendRequestDTO.swift
//  Spawn-App-iOS-SwiftUI
//
//  Created by Daniel Agapov on 2025-01-20.
//

import Foundation

/// as defined in the back-end `FetchFriendRequestDTO.java`
struct FetchFriendRequestDTO: Identifiable, Codable, Hashable, Sendable {
	static func == (lhs: FetchFriendRequestDTO, rhs: FetchFriendRequestDTO) -> Bool {
		return lhs.id == rhs.id
	}

	var id: UUID
	var senderUser: BaseUserDTO
	var mutualFriendCount: Int?
	/// Up to 3 preview mutual friends. Missing on older servers, so it decodes to an empty array.
	var mutualFriends: [MinimalFriendDTO] = []

	enum CodingKeys: String, CodingKey {
		case id, senderUser, mutualFriendCount, mutualFriends
	}

	init(from decoder: Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		id = try container.decode(UUID.self, forKey: .id)
		senderUser = try container.decode(BaseUserDTO.self, forKey: .senderUser)
		mutualFriendCount = try container.decodeIfPresent(Int.self, forKey: .mutualFriendCount)
		mutualFriends = try container.decodeIfPresent([MinimalFriendDTO].self, forKey: .mutualFriends) ?? []
	}

	init(
		id: UUID = UUID(), senderUser: BaseUserDTO, mutualFriendCount: Int? = 0,
		mutualFriends: [MinimalFriendDTO] = []
	) {
		self.id = id
		self.senderUser = senderUser
		self.mutualFriendCount = mutualFriendCount
		self.mutualFriends = mutualFriends
	}
}

extension FetchFriendRequestDTO {
	static let mockFriendRequests: [FetchFriendRequestDTO] = [
		FetchFriendRequestDTO(
			id: UUID(), senderUser: BaseUserDTO.alexRivera),
		FetchFriendRequestDTO(
			id: UUID(),
			senderUser: BaseUserDTO.samCarter,
			mutualFriendCount: 2,
			mutualFriends: [.alexRivera, .jamieBrooks]
		),
	]

	static let mockSentFriendRequests: [FetchFriendRequestDTO] = [
		FetchFriendRequestDTO(
			id: UUID(), senderUser: BaseUserDTO.jamieBrooks),
		FetchFriendRequestDTO(
			id: UUID(),
			senderUser: BaseUserDTO.alexRivera,
			mutualFriendCount: 1
		),
	]

	// Alias for consistency
	static let mockOutgoingFriendRequests: [FetchFriendRequestDTO] = mockSentFriendRequests
}
