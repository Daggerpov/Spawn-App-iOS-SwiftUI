//
//  RecommendedFriendUserDTO.swift
//  Spawn-App-iOS-SwiftUI
//
//  Created by Daniel Agapov on 3/7/25.
//

import Foundation

struct RecommendedFriendUserDTO: Identifiable, Codable, Hashable, Nameable, Sendable {
	static func == (lhs: RecommendedFriendUserDTO, rhs: RecommendedFriendUserDTO) -> Bool {
		return lhs.id == rhs.id
	}

	var id: UUID
	var username: String?
	var profilePicture: String?
	var name: String?
	var bio: String?
	var email: String?
	var mutualFriendCount: Int?
	var sharedActivitiesCount: Int?
	var relationshipStatus: UserRelationshipType?
	var pendingFriendRequestId: UUID?
	/// Up to 3 preview entries of the mutual friends (the back-end sends `mutualFriendCount` for the total).
	/// Missing on older servers, so it decodes to an empty array.
	var mutualFriends: [MinimalFriendDTO] = []

	enum CodingKeys: String, CodingKey {
		case id, username, profilePicture, name, bio, email, mutualFriendCount, sharedActivitiesCount
		case relationshipStatus, pendingFriendRequestId, mutualFriends
	}

	init(from decoder: Decoder) throws {
		let container = try decoder.container(keyedBy: CodingKeys.self)
		id = try container.decode(UUID.self, forKey: .id)
		username = try container.decodeIfPresent(String.self, forKey: .username)
		profilePicture = try container.decodeIfPresent(String.self, forKey: .profilePicture)
		name = try container.decodeIfPresent(String.self, forKey: .name)
		bio = try container.decodeIfPresent(String.self, forKey: .bio)
		email = try container.decodeIfPresent(String.self, forKey: .email)
		mutualFriendCount = try container.decodeIfPresent(Int.self, forKey: .mutualFriendCount)
		sharedActivitiesCount = try container.decodeIfPresent(Int.self, forKey: .sharedActivitiesCount)
		relationshipStatus = try container.decodeIfPresent(UserRelationshipType.self, forKey: .relationshipStatus)
		pendingFriendRequestId = try container.decodeIfPresent(UUID.self, forKey: .pendingFriendRequestId)
		mutualFriends = try container.decodeIfPresent([MinimalFriendDTO].self, forKey: .mutualFriends) ?? []
	}

	init(
		id: UUID,
		username: String? = nil,
		profilePicture: String? = nil,
		name: String? = nil,
		bio: String? = nil,
		email: String?,
		mutualFriendCount: Int? = 0,
		sharedActivitiesCount: Int? = 0,
		relationshipStatus: UserRelationshipType? = .recommendedFriend,
		pendingFriendRequestId: UUID? = nil,
		mutualFriends: [MinimalFriendDTO] = []
	) {
		self.id = id
		self.username = username
		self.profilePicture = profilePicture
		self.name = name
		self.bio = bio
		self.email = email
		self.mutualFriendCount = mutualFriendCount
		self.sharedActivitiesCount = sharedActivitiesCount
		self.relationshipStatus = relationshipStatus
		self.pendingFriendRequestId = pendingFriendRequestId
		self.mutualFriends = mutualFriends
	}
}

extension RecommendedFriendUserDTO {
	static let alexRivera: RecommendedFriendUserDTO = {
		let id: UUID = UUID()
		return RecommendedFriendUserDTO(
			id: id,
			username: "alexrivera",
			profilePicture: "Alex_Rivera_pfp",
			name: "Alex Rivera",
			bio: "This is my bio.",
			email: "alex@example.com"
		)
	}()

	static let samCarter: RecommendedFriendUserDTO = {
		let id: UUID = UUID()
		return RecommendedFriendUserDTO(
			id: id,
			username: "samcarter",
			profilePicture: "Sam_Carter_pfp",
			name: "Sam Carter",
			bio: "This is my bio.",
			email: "sam@example.com",
			mutualFriendCount: 4,
			mutualFriends: [.alexRivera, .jamieBrooks, .taylorReed]
		)
	}()

	static let jamieBrooks: RecommendedFriendUserDTO = RecommendedFriendUserDTO(
		id: UUID(),
		username: "jamiebrooks",
		profilePicture: "Jamie_Brooks_pfp",
		name: "Jamie Brooks",
		bio: "This is my bio.",
		email: "jamieBrooks@gmail.com",
		mutualFriendCount: 2,
		sharedActivitiesCount: 3,
		mutualFriends: [.alexRivera, .samCarter]
	)

	static let mockUsers: [RecommendedFriendUserDTO] = {
		return [alexRivera, samCarter, jamieBrooks]
	}()
}
