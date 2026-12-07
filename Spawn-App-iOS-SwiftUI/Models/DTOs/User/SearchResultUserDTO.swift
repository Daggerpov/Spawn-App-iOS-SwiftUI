//
//  SearchResultUserDTO.swift
//  Spawn-App-iOS-SwiftUI
//
//  Created by Daniel Agapov on 2025-01-25.
//

import Foundation

/// Matches the backend SearchResultUserDTO class
struct SearchResultUserDTO: Identifiable, Codable, Hashable, Sendable {
	var id: UUID { user.id }

	var user: BaseUserDTO
	var relationshipType: UserRelationshipType
	var mutualFriendCount: Int?  // Optional, only for recommended friends
	var friendRequestId: UUID?  // Optional, only for friend requests
	/// Up to 3 preview mutual friends; only non-empty for recommended friends. Missing on older servers.
	var mutualFriends: [MinimalFriendDTO] = []

	enum CodingKeys: String, CodingKey {
		case user, relationshipType, mutualFriendCount, friendRequestId, mutualFriends
	}

	init(from decoder: Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		user = try container.decode(BaseUserDTO.self, forKey: .user)
		relationshipType = try container.decode(UserRelationshipType.self, forKey: .relationshipType)
		mutualFriendCount = try container.decodeIfPresent(Int.self, forKey: .mutualFriendCount)
		friendRequestId = try container.decodeIfPresent(UUID.self, forKey: .friendRequestId)
		mutualFriends = try container.decodeIfPresent([MinimalFriendDTO].self, forKey: .mutualFriends) ?? []
	}

	init(
		user: BaseUserDTO,
		relationshipType: UserRelationshipType,
		mutualFriendCount: Int? = nil,
		friendRequestId: UUID? = nil,
		mutualFriends: [MinimalFriendDTO] = []
	) {
		self.user = user
		self.relationshipType = relationshipType
		self.mutualFriendCount = mutualFriendCount
		self.friendRequestId = friendRequestId
		self.mutualFriends = mutualFriends
	}
}
