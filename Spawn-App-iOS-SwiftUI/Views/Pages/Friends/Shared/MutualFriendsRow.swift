//
//  MutualFriendsRow.swift
//  Spawn-App-iOS-SwiftUI
//

import SwiftUI

/// A single small circular avatar for a mutual friend. Uses the bundled mock image when mocking.
struct MutualFriendAvatar: View {
	let friend: MinimalFriendDTO
	var size: CGFloat = 20

	var body: some View {
		Group {
			if MockAPIService.isMocking, let pfp = friend.profilePicture {
				Image(pfp)
					.resizable()
					.scaledToFill()
					.frame(width: size, height: size)
					.clipShape(Circle())
			} else if let pfp = friend.profilePicture, !MockAPIService.isMocking {
				CachedProfileImageFlexible(userId: friend.id, url: URL(string: pfp), width: size, height: size)
			} else {
				Circle()
					.fill(Color.gray)
					.frame(width: size, height: size)
					.overlay(
						Image(systemName: "person.fill")
							.resizable()
							.scaledToFit()
							.frame(width: size * 0.5, height: size * 0.5)
							.foregroundColor(.white.opacity(0.7))
					)
			}
		}
		.overlay(Circle().stroke(universalBackgroundColor, lineWidth: 1.5))
	}
}

/// "N mutual friends" with a stack of up to 3 overlapping, tappable avatars. Each avatar opens that friend's profile.
struct MutualFriendsRow: View {
	let count: Int
	let friends: [MinimalFriendDTO]
	var avatarSize: CGFloat = 20

	private var previewFriends: [MinimalFriendDTO] { Array(friends.prefix(3)) }

	var body: some View {
		HStack(spacing: 6) {
			HStack(spacing: -avatarSize * 0.35) {
				ForEach(Array(previewFriends.enumerated()), id: \.element.id) { index, friend in
					NavigationLink(destination: UserProfileView(user: friend)) {
						MutualFriendAvatar(friend: friend, size: avatarSize)
					}
					.buttonStyle(PlainButtonStyle())
					.zIndex(Double(previewFriends.count - index))
					.accessibilityLabel("Mutual friend \(FormatterService.shared.formatName(user: friend))")
				}
			}

			Text("\(count) mutual friend\(count == 1 ? "" : "s")")
				.font(.onestRegular(size: 12))
				.foregroundColor(Color.gray)
		}
	}
}
