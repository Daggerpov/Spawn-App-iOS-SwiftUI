//
//  FriendsView.swift
//  Spawn-App-iOS-SwiftUI
//
//  Created by Daniel Agapov on 2025-05-24.
//

import SwiftUI

struct FriendsView: View {
	let user: BaseUserDTO
	// CRITICAL: With @Observable, we must NOT recreate the viewModel in init
	// The viewModel must be passed from the parent that owns it via @State
	var viewModel: FriendsTabViewModel

	// Deep link parameters
	@Binding var deepLinkedProfileId: UUID?
	@Binding var shouldShowDeepLinkedProfile: Bool
	@Binding private var showFriendRequests: Bool
	private let notificationId: UUID?
	@State private var isFetchingDeepLinkedProfile = false
	/// The profile opened from a link, pushed onto this tab's navigation stack.
	@State private var deepLinkedUser: BaseUserDTO?

	// Use shared navigation manager for pop-to-root functionality
	var tabNavigationManager = TabNavigationManager.shared

	init(
		user: BaseUserDTO,
		viewModel: FriendsTabViewModel,
		deepLinkedProfileId: Binding<UUID?> = .constant(nil),
		shouldShowDeepLinkedProfile: Binding<Bool> = .constant(false),
		showFriendRequests: Binding<Bool> = .constant(false),
		notificationId: UUID? = nil
	) {
		self.user = user
		self.viewModel = viewModel
		self._deepLinkedProfileId = deepLinkedProfileId
		self._shouldShowDeepLinkedProfile = shouldShowDeepLinkedProfile
		self._showFriendRequests = showFriendRequests
		self.notificationId = notificationId
	}

	var body: some View {
		ZStack {
			NavigationStack {
				VStack {
					VStack(spacing: 12) {
						FriendRequestNavButtonView
						inviteFriendsButton
					}
					.padding(.top, 25)
					.padding(.horizontal, 25)
					FriendsTabView(user: user, viewModel: viewModel)
				}
				.background(universalBackgroundColor)
				.navigationBarHidden(true)
				.navigationDestination(isPresented: $showFriendRequests) {
					FriendRequestsView(userId: user.id)
				}
				.navigationDestination(item: $deepLinkedUser) { linkedUser in
					UserProfileView(user: linkedUser)
				}
			}
			.id("\(tabNavigationManager.friendsNavigationId)-\(notificationId?.uuidString ?? "default")")
		}
		.task {
			// CRITICAL FIX: Use MainActor task to respect navigation lifecycle
			// Previous implementation used Task.detached which broke automatic cancellation
			// MainActor tasks respect view lifecycle and cancel automatically on disappear
			Task { @MainActor in
				guard !Task.isCancelled else {
					return
				}

				await viewModel.fetchIncomingFriendRequests()

				guard !Task.isCancelled else {
					return
				}
			}
		}
		.onAppear {
			// Handle deep link if one is pending when view appears
			if shouldShowDeepLinkedProfile, let profileId = deepLinkedProfileId {
				handleDeepLinkedProfile(profileId)
			}
		}
		.onChange(of: shouldShowDeepLinkedProfile) { _, shouldShow in
			if shouldShow, let profileId = deepLinkedProfileId {
				handleDeepLinkedProfile(profileId)
			}
		}
	}

	// MARK: - Deep Link Handling
	private func handleDeepLinkedProfile(_ profileId: UUID) {
		print("🎯 FriendsView: Handling deep linked profile: \(profileId)")

		guard !isFetchingDeepLinkedProfile else {
			print("⚠️ FriendsView: Already fetching deep linked profile, ignoring")
			return
		}

		// Your own link is handled by ContentView (it opens your Profile tab); never push yourself here
		guard profileId != user.id else {
			shouldShowDeepLinkedProfile = false
			deepLinkedProfileId = nil
			return
		}

		isFetchingDeepLinkedProfile = true

		Task {
			do {
				// Fetch the profile from the API using DataService
				print("🔄 FriendsView: Fetching profile from API")
				let dataService = DataService.shared

				// Use DataService to fetch profile info
				let result: DataResult<BaseUserDTO> = await dataService.read(
					.profileInfo(userId: profileId, requestingUserId: user.id),
					cachePolicy: .apiOnly  // Always fetch latest for deep links
				)

				// Handle the result
				switch result {
				case .success(let fetchedUser, source: _):
					// Navigate to the profile
					await MainActor.run {
						deepLinkedUser = fetchedUser

						// Clean up deep link state
						shouldShowDeepLinkedProfile = false
						deepLinkedProfileId = nil
						isFetchingDeepLinkedProfile = false

						print("🎯 FriendsView: Successfully navigated to profile")
					}

				case .failure(let error):
					print("❌ FriendsView: Failed to fetch deep linked profile: \(error)")
					print("❌ FriendsView: Error details - Profile ID: \(profileId)")

					await MainActor.run {
						shouldShowDeepLinkedProfile = false
						deepLinkedProfileId = nil
						isFetchingDeepLinkedProfile = false

						// A deleted profile and a failed request read differently, same as share-code links
						DeepLinkManager.shared.showFailure(DeepLinkFailure.from(error, target: .profile))
					}
				}

			} catch {
				print("❌ FriendsView: Unexpected error: \(error)")
				await MainActor.run {
					shouldShowDeepLinkedProfile = false
					deepLinkedProfileId = nil
					isFetchingDeepLinkedProfile = false
				}
			}
		}
	}
}

struct BaseFriendNavButtonView: View {
	var iconImageName: String
	var topText: String
	var bottomText: String

	var body: some View {
		HStack {
			VStack {
				HStack {
					Text(topText)
						.onestSubheadline()
						.multilineTextAlignment(.leading)
						.lineLimit(1)
						.fixedSize(horizontal: true, vertical: false)
						.padding(.bottom, 6)
					Spacer()
				}
				HStack {
					Text(bottomText)
						.onestSmallText()
						.multilineTextAlignment(.leading)
						.fixedSize(horizontal: true, vertical: false)
						.lineLimit(1)
					Spacer()
				}
			}
			.font(.caption)
			.foregroundColor(.white)
			.padding(.leading, 8)
			.padding(.vertical, 8)
			Image(iconImageName)
				.resizable()
				.frame(width: 50, height: 50)
		}
		.background(universalSecondaryColor)
		.cornerRadius(12)
	}
}

extension FriendsView {
	/// Opens the share sheet with a link to getspawn.com, for friends who aren't on Spawn yet.
	var inviteFriendsButton: some View {
		ShareLink(item: ServiceConstants.inviteFriendsShareText) {
			HStack(spacing: 8) {
				Image(systemName: "square.and.arrow.up")
					.font(.system(size: 16, weight: .semibold))
				Text("Invite friends to Spawn")
					.font(.onestSemiBold(size: 17))
				Spacer()
			}
			.foregroundColor(Color(hex: figmaSoftBlueHex))
			.padding(16)
			.background(
				RoundedRectangle(cornerRadius: 12)
					.stroke(Color(hex: figmaSoftBlueHex), lineWidth: 1)
			)
		}
	}

	var FriendRequestNavButtonView: some View {
		NavigationLink(destination: {
			FriendRequestsView(userId: user.id)
		}) {
			HStack {
				HStack(spacing: 8) {
					Text("Friend Requests")
						.font(.onestSemiBold(size: 17))
						.foregroundColor(.white)

					// Only show red indicator if there are friend requests
					if viewModel.incomingFriendRequests.count > 0 {
						Text("\(viewModel.incomingFriendRequests.count)")
							.font(.onestSemiBold(size: 12))
							.foregroundColor(.white)
							.padding(.horizontal, 6)
							.frame(minWidth: 20, minHeight: 20)
							.background(Color(hex: colorsRed500))
							.clipShape(Capsule())
					}
				}

				Spacer()

				Text("View All >")
					.font(.onestSemiBold(size: 16))
					.foregroundColor(Color(red: 1, green: 1, blue: 1).opacity(0.80))
			}
			.padding(16)
			.background(Color(hex: figmaSoftBlueHex))
			.cornerRadius(12)
		}
	}
}

@available(iOS 17.0, *)
#Preview {
	// Create a mock view model with hardcoded data
	let mockViewModel = FriendsTabViewModel(userId: BaseUserDTO.alexRivera.id)

	// Add hardcoded friends data
	mockViewModel.friends = [
		FullFriendUserDTO.samCarter,
		FullFriendUserDTO(
			id: UUID(),
			username: "sarah_dev",
			profilePicture: "Jamie_Brooks_pfp",
			name: "Sarah Johnson",
			bio: "Software engineer who loves hiking and coffee",
			email: "sarah.johnson@example.com"
		),
		FullFriendUserDTO(
			id: UUID(),
			username: "mike_fitness",
			profilePicture: "Alex_Rivera_pfp",
			name: "Mike Chen",
			bio: "Fitness enthusiast and basketball player",
			email: "mike.chen@example.com"
		),
		FullFriendUserDTO(
			id: UUID(),
			username: "emma_artist",
			profilePicture: "Sam_Carter_pfp",
			name: "Emma Wilson",
			bio: "Digital artist and UI/UX designer",
			email: "emma.wilson@example.com"
		),
		FullFriendUserDTO(
			id: UUID(),
			username: "alex_gamer",
			profilePicture: "Jamie_Brooks_pfp",
			name: "Alex Rodriguez",
			bio: "Gaming enthusiast and tech blogger",
			email: "alex.rodriguez@example.com"
		),
	]

	// Add hardcoded recommended friends data
	mockViewModel.recommendedFriends = [
		RecommendedFriendUserDTO.jamieBrooks,
		RecommendedFriendUserDTO(
			id: UUID(),
			username: "jake_music",
			profilePicture: "Alex_Rivera_pfp",
			name: "Jake Thompson",
			bio: "Musician and music producer",
			email: "jake.thompson@example.com",
			mutualFriendCount: 3,
			sharedActivitiesCount: 1
		),
		RecommendedFriendUserDTO(
			id: UUID(),
			username: "lily_chef",
			profilePicture: "Sam_Carter_pfp",
			name: "Lily Park",
			bio: "Professional chef and food blogger",
			email: "lily.park@example.com",
			mutualFriendCount: 2,
			sharedActivitiesCount: 4
		),
		RecommendedFriendUserDTO(
			id: UUID(),
			username: "tom_traveler",
			profilePicture: "Jamie_Brooks_pfp",
			name: "Tom Anderson",
			bio: "Travel photographer and adventure seeker",
			email: "tom.anderson@example.com",
			mutualFriendCount: 1,
			sharedActivitiesCount: 2
		),
		RecommendedFriendUserDTO(
			id: UUID(),
			username: "nina_writer",
			profilePicture: "Alex_Rivera_pfp",
			name: "Nina Martinez",
			bio: "Writer and book club organizer",
			email: "nina.martinez@example.com",
			mutualFriendCount: 4,
			sharedActivitiesCount: 0
		),
	]

	// Set filtered lists to show the data
	mockViewModel.filteredFriends = mockViewModel.friends
	mockViewModel.filteredRecommendedFriends = mockViewModel.recommendedFriends

	// Add some incoming friend requests for the notification badge
	mockViewModel.incomingFriendRequests = [
		FetchFriendRequestDTO(
			id: UUID(),
			senderUser: BaseUserDTO(
				id: UUID(),
				username: "new_friend1",
				profilePicture: "Sam_Carter_pfp",
				name: "Chris Davis",
				bio: "New to the area, looking to make friends!",
				email: "chris.davis@example.com"
			),
			mutualFriendCount: 1
		),
		FetchFriendRequestDTO(
			id: UUID(),
			senderUser: BaseUserDTO(
				id: UUID(),
				username: "new_friend2",
				profilePicture: "Jamie_Brooks_pfp",
				name: "Maya Patel",
				bio: "Love outdoor activities and board games",
				email: "maya.patel@example.com"
			),
			mutualFriendCount: 2
		),
	]

	return FriendsView(user: .alexRivera, viewModel: mockViewModel)
		.environmentObject(AppCache.shared)
}
