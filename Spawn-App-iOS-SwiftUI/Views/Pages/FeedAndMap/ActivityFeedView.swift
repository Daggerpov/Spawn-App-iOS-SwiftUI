//
//  ActivityFeed.swift
//  Spawn-App-iOS-SwiftUI
//
//  Created by Shane on 5/31/25.
//
import SwiftUI

struct ActivityFeedView: View {
	var user: BaseUserDTO
	var viewModel: FeedViewModel
	@ObservedObject private var locationManager = LocationManager.shared
	private var tutorialViewModel = TutorialViewModel.shared
	@State private var showingActivityPopup: Bool = false
	@State private var activityInPopup: FullFeedActivityDTO?
	@State private var colorInPopup: Color?
	@Binding private var selectedTab: TabType
	private let bottomSubHeadingPadding: CGFloat = 14
	@State private var showFullActivitiesList: Bool = false
	@Environment(\.dismiss) private var dismiss

	// Convert non-optional selectedTab to optional for ActivityPopupDrawer
	private var optionalSelectedTab: Binding<TabType?> {
		Binding<TabType?>(
			get: { selectedTab },
			set: { newValue in
				if let newValue = newValue {
					selectedTab = newValue
				}
			}
		)
	}

	// Deep link parameters
	@Binding var deepLinkedActivityId: UUID?
	@Binding var shouldShowDeepLinkedActivity: Bool
	@State private var isFetchingDeepLinkedActivity = false

	// Tutorial state
	@State private var showTutorialPreConfirmation = false
	@State private var tutorialSelectedActivityType: ActivityTypeDTO?
	@State private var activityTypesFrame: CGRect = .zero

	init(
		user: BaseUserDTO, viewModel: FeedViewModel, selectedTab: Binding<TabType>,
		deepLinkedActivityId: Binding<UUID?> = .constant(nil),
		shouldShowDeepLinkedActivity: Binding<Bool> = .constant(false)
	) {
		self.user = user
		self.viewModel = viewModel
		self._selectedTab = selectedTab
		self._deepLinkedActivityId = deepLinkedActivityId
		self._shouldShowDeepLinkedActivity = shouldShowDeepLinkedActivity
	}

	var body: some View {
		ZStack {
			HomeFeedBackground()
				.ignoresSafeArea()

			VStack(alignment: .leading, spacing: 0) {
				HeaderView(user: user)
					.padding(.bottom, 30)
					.padding(.top, 60)
					.padding(.horizontal, screenEdgePadding())

				// Spawn In! row
				seeAllActivityTypesButton
					.padding(.bottom, 20)
					.padding(.horizontal, screenEdgePadding())

				// Activity Types row
				activityTypeListView
					.background(
						GeometryReader { geo in
							Color.clear
								.preference(
									key: ActivityTypesFrameKey.self,
									value: geo.frame(in: .global)
								)
						}
					)
					.padding(.bottom, 30)
					.padding(.horizontal, screenEdgePadding())

				// Activities in Your Area row
				seeAllActivitiesButton
					.padding(.bottom, 14)
					.padding(.horizontal, screenEdgePadding())

				// Activities - no container padding, cards will handle their own
				ActivityListView(
					viewModel: viewModel,
					user: user,
					callback: { activity, color in
						activityInPopup = activity
						colorInPopup = color
						showingActivityPopup = true
					},
					selectedTab: Binding(
						get: { selectedTab },
						set: { if let newValue = $0 { selectedTab = newValue } }
					)
				)
			}
			.onAppear {
				// Note: Data fetching and timer management now handled globally in ContentView
			}
			.onDisappear {
				// Note: Data fetching and timer management now handled globally in ContentView
			}
		}
		.onChange(of: showingActivityPopup) { _, isShowing in
			if isShowing, let activity = activityInPopup, let color = colorInPopup {
				// Post notification to show global popup
				NotificationCenter.default.post(
					name: .showGlobalActivityPopup,
					object: nil,
					userInfo: ["activity": activity, "color": color]
				)
				// Reset local state since global popup will handle it
				showingActivityPopup = false
				activityInPopup = nil
				colorInPopup = nil
			}
		}
		.onPreferenceChange(ActivityTypesFrameKey.self) { frame in
			activityTypesFrame = frame
		}
		.overlay(
			TutorialOverlayView(activityTypesFrame: activityTypesFrame)
		)
		.overlay(
			// Tutorial pre-confirmation popup
			Group {
				if showTutorialPreConfirmation, let activityType = tutorialSelectedActivityType {
					TutorialActivityPreConfirmationView(
						activityType: activityType.title,
						onContinue: {
							showTutorialPreConfirmation = false

							// Navigate to activities view
							selectedTab = TabType.activities

							// Initialize with selected activity type and skip people management if no friends
							Task { @MainActor in
								try? await Task.sleep(for: .seconds(0.1))
								if tutorialViewModel.userHasFriends() {
									// Has friends - go through normal flow
									ActivityCreationViewModel.initializeWithSelectedActivityType(activityType)
								} else {
									// No friends - skip to date/time selection
									ActivityCreationViewModel.initializeWithSelectedActivityType(activityType)
									// Set to start at dateTime step instead of activityType
									// This will be handled in ActivityCreationView
								}
							}
						},
						onCancel: {
							showTutorialPreConfirmation = false
							tutorialSelectedActivityType = nil
						}
					)
				}
			}
		)
		.onChange(of: showingActivityPopup) { _, isShowing in
			if !isShowing {
				// Clean up when popup is dismissed
				Task { @MainActor in
					try? await Task.sleep(for: .seconds(0.1))
					activityInPopup = nil
					colorInPopup = nil
				}
			}
		}
		.onChange(of: shouldShowDeepLinkedActivity) { _, shouldShow in
			print(
				"🔗 ActivityFeedView onChange: shouldShowDeepLinkedActivity changed to \(shouldShow), activityId: \(deepLinkedActivityId?.uuidString ?? "nil")"
			)
			if shouldShow, let activityId = deepLinkedActivityId {
				print("🔗 ActivityFeedView onChange: Calling handleDeepLinkedActivity with \(activityId)")
				handleDeepLinkedActivity(activityId)
			}
		}
		.onAppear {
			// Check if tutorial should start
			if tutorialViewModel.tutorialState == .notStarted {
				let hasCompleted = UserDefaults.standard.bool(forKey: "HasCompletedFirstActivityTutorial")
				if !hasCompleted && UserAuthViewModel.shared.hasCompletedOnboarding {
					tutorialViewModel.startTutorial()
				}
			}

			// Handle deep link if one is pending when view appears
			if shouldShowDeepLinkedActivity, let activityId = deepLinkedActivityId {
				handleDeepLinkedActivity(activityId)
			}
		}
	}

	var seeAllActivityTypesButton: some View {
		Button(action: {
			// Reset activity creation view model to ensure no pre-selection
			ActivityCreationViewModel.reInitialize()
			selectedTab = TabType.activities
		}) {
			sectionHeader("Spawn in!")
		}
	}
	var seeAllActivitiesButton: some View {
		Button(action: { showFullActivitiesList = true }) {
			sectionHeader("See what’s happening")
		}
		.fullScreenCover(isPresented: $showFullActivitiesList) {
			FullscreenActivityListView(viewModel: viewModel, user: user) { activity, color in
				activityInPopup = activity
				colorInPopup = color
				showingActivityPopup = true
			}
		}
	}
	/// Figma section header (node 2802:4770): navy SemiBold 20 title followed by a round chevron.
	/// The whole row opens the "see all" screen that the old trailing "See All" link did.
	func sectionHeader(_ title: String) -> some View {
		HStack(spacing: 8) {
			Text(title)
				.font(.onestSemiBold(size: 20))
				.foregroundColor(universalHeadingColor)
			Image(systemName: "chevron.right")
				.font(.system(size: 11, weight: .bold))
				.foregroundColor(Color(hex: figmaNavyHex))
				.frame(width: 24, height: 24)
				.background(Circle().fill(Color(hex: figmaChevronCircleHex)))
			Spacer()
		}
		.contentShape(Rectangle())
	}

	// MARK: - Deep Link Handling
	private func handleDeepLinkedActivity(_ activityId: UUID) {
		print("🎯 ActivityFeedView: Handling deep linked activity: \(activityId)")

		guard !isFetchingDeepLinkedActivity else {
			print("⚠️ ActivityFeedView: Already fetching deep linked activity, ignoring")
			return
		}

		isFetchingDeepLinkedActivity = true

		Task {
			do {
				// First check if the activity is already in our current activities list
				if let existingActivity = viewModel.activities.first(where: { $0.id == activityId }) {
					await MainActor.run {
						activityInPopup = existingActivity
						colorInPopup = ActivityColorService.shared.getColorForActivity(activityId)
						showingActivityPopup = true
						shouldShowDeepLinkedActivity = false
						deepLinkedActivityId = nil
						isFetchingDeepLinkedActivity = false
						print(
							"🎯 ActivityFeedView: Set popup state for existing activity - showing: \(showingActivityPopup), activity: \(existingActivity.title ?? "No title")"
						)
					}
					return
				}

				// If not found in current activities, fetch from API using DataService
				print("🔄 ActivityFeedView: Activity not in current feed, fetching from API")
				let dataService = DataService.shared

				// Look the activity up first without joining: an ended activity opens read-only, and the host or
				// someone already going doesn't need to be added.
				let result: DataResult<FullFeedActivityDTO> = await dataService.read(
					.activity(activityId: activityId, requestingUserId: user.id, autoJoin: false),
					cachePolicy: .apiOnly  // Always fetch latest for deep links
				)

				// Handle the result
				switch result {
				case .success(var activity, source: _):
					let isEnded = activity.isExpired == true
					let alreadyIn =
						activity.isSelfOwned == true || activity.creatorUser.id == user.id
						|| activity.participationStatus == .participating
					var didJoin = false

					if !isEnded && !alreadyIn {
						let joinResult: DataResult<FullFeedActivityDTO> = await dataService.read(
							.activity(activityId: activityId, requestingUserId: user.id, autoJoin: true),
							cachePolicy: .apiOnly
						)
						if case .success(let joinedActivity, source: _) = joinResult {
							activity = joinedActivity
							didJoin = true
						} else {
							// Full, or the join request failed: still show the activity so they can try Spawn In!
							print("⚠️ ActivityFeedView: Couldn't auto-join deep linked activity \(activityId)")
						}
					}

					await MainActor.run {
						// Ensure we're setting all required state atomically
						activityInPopup = activity
						colorInPopup = ActivityColorService.shared.getColorForActivity(activityId)

						// Clear deep link state first
						shouldShowDeepLinkedActivity = false
						deepLinkedActivityId = nil
						isFetchingDeepLinkedActivity = false

						if didJoin {
							InAppNotificationManager.shared.showNotification(
								title: "You're invited!",
								message: "You've been added to this activity. Check it out!",
								type: .success,
								duration: 4.0
							)
						}

						// Force a small delay to ensure UI is ready, then show popup
						Task { @MainActor in
							try? await Task.sleep(for: .seconds(0.1))
							showingActivityPopup = true
							print(
								"🎯 ActivityFeedView: Set popup state - showing: \(showingActivityPopup), activity: \(activity.title ?? "No title")"
							)
						}
					}

				case .failure(let error):
					print("❌ ActivityFeedView: Failed to fetch deep linked activity: \(error)")
					print("❌ ActivityFeedView: Error details - Activity ID: \(activityId)")

					await MainActor.run {
						shouldShowDeepLinkedActivity = false
						deepLinkedActivityId = nil
						isFetchingDeepLinkedActivity = false

						// A deleted activity and a failed request read differently, same as share-code links
						DeepLinkManager.shared.showFailure(DeepLinkFailure.from(error, target: .activity))
					}
				}

			} catch {
				print("❌ ActivityFeedView: Unexpected error: \(error)")
				await MainActor.run {
					shouldShowDeepLinkedActivity = false
					deepLinkedActivityId = nil
					isFetchingDeepLinkedActivity = false
				}
			}
		}
	}
}

extension ActivityFeedView {
	var activityTypeListView: some View {
		HStack(spacing: 8) {
			// Show only first 4 activity types (sorted with pinned first) and make them tappable to pre-select
			// Add safety check to prevent array access issues during tutorial
			let activityTypesToShow = Array(viewModel.sortedActivityTypes.prefix(4))
			ForEach(activityTypesToShow, id: \.id) { activityType in
				ActivityTypeCardView(activityType: activityType) { selectedActivityTypeDTO in
					handleActivityTypeSelection(selectedActivityTypeDTO)
				}
				.tutorialHighlight(
					isHighlighted: tutorialViewModel.tutorialState == .activityTypeSelection,
					cornerRadius: 12
				)
				.allowsHitTesting(
					!tutorialViewModel.tutorialState.shouldRestrictNavigation
						|| tutorialViewModel.tutorialState.shouldShowTutorialOverlay
				)
			}
		}
	}

	private func handleActivityTypeSelection(_ selectedActivityTypeDTO: ActivityTypeDTO) {
		print("🎯 ActivityFeedView: Activity type '\(selectedActivityTypeDTO.title)' selected")

		// Check if we're in tutorial mode
		if case .activityTypeSelection = tutorialViewModel.tutorialState {
			// Tutorial flow
			tutorialSelectedActivityType = selectedActivityTypeDTO
			tutorialViewModel.handleActivityTypeSelection(selectedActivityTypeDTO)

			// Show the "You're about to..." popup
			showTutorialPreConfirmation = true

		} else {
			// Normal flow - set the activity type first, then navigate
			ActivityCreationViewModel.initializeWithSelectedActivityType(selectedActivityTypeDTO)
			selectedTab = TabType.activities
		}
	}
}

extension ActivityFeedView {
	var activityListView: some View {
		ScrollView {
			LazyVStack {
				if viewModel.activities.isEmpty {
					Image("NoActivitiesFound")
						.resizable()
						.frame(width: 125, height: 125)
					Text("No Activities Found")
						.font(.onestSemiBold(size: 32))
						.foregroundColor(universalAccentColor)
					Text("We couldn't find any activities nearby.\nStart one yourself and be spontaneous!")
						.font(.onestRegular(size: 16))
						.multilineTextAlignment(.center)
						.foregroundColor(figmaBlack300)
				} else {
					ForEach(0..<viewModel.activities.count, id: \.self) { activityIndex in
						ActivityCardView(
							userId: user.id,
							activity: viewModel.activities[activityIndex],
							color: figmaBlue,
							locationManager: locationManager,
							callback: { activity, color in
								activityInPopup = activity
								colorInPopup = color
								showingActivityPopup = true
							},
							selectedTab: Binding(
								get: { selectedTab },
								set: { if let newValue = $0 { selectedTab = newValue } }
							)
						)
					}
				}
			}
		}
		.refreshable {
			await viewModel.fetchAllData(forceRefresh: true)
		}
	}
}

@available(iOS 17, *)
#Preview("With Activities") {
	@Previewable @State var tab = TabType.home
	@Previewable @State var deepLinkedActivityId: UUID? = nil
	@Previewable @State var shouldShowDeepLinkedActivity = false
	let previewViewModel: FeedViewModel = {
		let viewModel = FeedViewModel(userId: BaseUserDTO.alexRivera.id)
		viewModel.activities = [
			FullFeedActivityDTO.mockDinnerActivity,
			FullFeedActivityDTO.mockSelfOwnedActivity,
			FullFeedActivityDTO.mockSelfOwnedActivity2,
		]
		return viewModel
	}()
	NavigationView {
		ActivityFeedView(
			user: .alexRivera,
			viewModel: previewViewModel,
			selectedTab: $tab,
			deepLinkedActivityId: $deepLinkedActivityId,
			shouldShowDeepLinkedActivity: $shouldShowDeepLinkedActivity
		)
	}
}

@available(iOS 17, *)
#Preview("Empty") {
	@Previewable @State var tab = TabType.home
	@Previewable @State var deepLinkedActivityId: UUID? = nil
	@Previewable @State var shouldShowDeepLinkedActivity = false
	let previewViewModel = FeedViewModel(
		userId: BaseUserDTO.alexRivera.id
	)
	NavigationView {
		ActivityFeedView(
			user: .alexRivera,
			viewModel: previewViewModel,
			selectedTab: $tab,
			deepLinkedActivityId: $deepLinkedActivityId,
			shouldShowDeepLinkedActivity: $shouldShowDeepLinkedActivity
		)
	}
}
