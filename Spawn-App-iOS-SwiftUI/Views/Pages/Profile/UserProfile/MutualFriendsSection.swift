//
//  MutualFriendsSection.swift
//  Spawn-App-iOS-SwiftUI
//

import SwiftUI

/// "Mutual friends" row on another user's profile: a horizontally scrolling list of avatar + first name,
/// each tappable to open that friend's profile.
struct MutualFriendsSection: View {
	let friends: [MinimalFriendDTO]

	private func displayName(for friend: MinimalFriendDTO) -> String {
		let fullName = FormatterService.shared.formatName(user: friend)
		return fullName.split(separator: " ").first.map(String.init) ?? fullName
	}

	var body: some View {
		VStack(alignment: .leading, spacing: 10) {
			Text("Mutual friends")
				.font(.onestSemiBold(size: 14))
				.foregroundColor(universalAccentColor)
				.padding(.horizontal, 25)

			ScrollView(.horizontal, showsIndicators: false) {
				HStack(spacing: 16) {
					ForEach(friends) { friend in
						NavigationLink(destination: UserProfileView(user: friend)) {
							VStack(spacing: 6) {
								MutualFriendAvatar(friend: friend, size: 48)
								Text(displayName(for: friend))
									.font(.onestRegular(size: 12))
									.foregroundColor(universalAccentColor)
									.lineLimit(1)
									.frame(maxWidth: 64)
							}
						}
						.buttonStyle(PlainButtonStyle())
						.accessibilityLabel("Mutual friend \(FormatterService.shared.formatName(user: friend))")
					}
				}
				.padding(.horizontal, 25)
			}
		}
		.padding(.top, 8)
	}
}
