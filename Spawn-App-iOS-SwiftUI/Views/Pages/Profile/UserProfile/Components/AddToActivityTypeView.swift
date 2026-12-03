import SwiftUI

struct AddToActivityTypeView: View {
	let user: Nameable
	/// In a sheet there's no tab bar to clear, so Save sits at the bottom of the screen
	var isPresentedAsSheet: Bool = false
	@Environment(\.presentationMode) var presentationMode
	@State private var selectedActivityTypes: Set<UUID> = []
	@StateObject private var viewModel = AddToActivityTypeViewModel()
	@State private var showCreateActivityType = false
	@State private var newActivityTypeDTO = ActivityTypeDTO.createNew()
	@State private var activityTypeIdsBeforeCreate: Set<UUID> = []

	var body: some View {
		GeometryReader { geometry in
			ZStack {
				// Background
				universalBackgroundColor
					.ignoresSafeArea()

				VStack(spacing: 0) {
					// Custom header
					HStack {
						Button(action: {
							presentationMode.wrappedValue.dismiss()
						}) {
							Image(systemName: "chevron.left")
								.font(.system(size: 18, weight: .medium))
								.foregroundColor(universalAccentColor)
						}

						Spacer()

						Text("Add to Activity Type")
							.font(.onestMedium(size: 20))
							.foregroundColor(universalAccentColor)

						Spacer()

						Image(systemName: "chevron.left")
							.font(.system(size: 18, weight: .medium))
							.foregroundColor(.clear)
					}
					.padding(.horizontal, 24)
					.padding(.top, 8)
					.padding(.bottom, 8)

					// Main content
					ScrollView {
						VStack(spacing: 24) {
							profileSection

							if viewModel.isLoading {
								ProgressView("Loading activity types...")
									.font(.onestRegular(size: 16))
									.foregroundColor(universalAccentColor)
									.padding()
							} else {
								activityTypeGrid
							}

							if let errorMessage = viewModel.errorMessage {
								Text(errorMessage)
									.font(.onestRegular(size: 14))
									.foregroundColor(.red)
									.multilineTextAlignment(.center)
									.padding(.horizontal)
							}

							Spacer(minLength: 100)
						}
						.padding(.horizontal, 16)
						.padding(.top, 20)
					}

					// Save button at the bottom, just above the tab bar like the Figma frame
					saveButton
						.padding(.horizontal, 16)
						.padding(.bottom, saveButtonBottomPadding(safeAreaBottom: geometry.safeAreaInsets.bottom))
				}
			}
		}
		.navigationBarHidden(true)
		.task {
			await viewModel.loadActivityTypes()
		}
		.sheet(
			isPresented: $showCreateActivityType,
			onDismiss: {
				newActivityTypeDTO = ActivityTypeDTO.createNew()
				Task { await selectNewlyCreatedActivityTypes() }
			},
			content: {
				NavigationStack {
					ActivityTypeEditView(activityTypeDTO: newActivityTypeDTO) {
						showCreateActivityType = false
					}
				}
			}
		)
	}

	/// After the create sheet closes, reload the types and select the one that was just made,
	/// so Save adds this friend to it
	private func selectNewlyCreatedActivityTypes() async {
		await viewModel.loadActivityTypes(forceRefresh: true)
		let newIds = Set(viewModel.activityTypes.map(\.id)).subtracting(activityTypeIdsBeforeCreate)
		selectedActivityTypes.formUnion(newIds)
	}

	/// Pushed inside a tab, the floating tab bar covers the bottom of this screen. WithTabBarBinding pads
	/// tab content by 92pt but draws the 72pt bar 80pt up from the bottom (100pt on home-button phones),
	/// so the bar overlaps the last 60pt (80pt). Keep Save 12pt above it, or 16pt above the bottom in a sheet.
	private func saveButtonBottomPadding(safeAreaBottom: CGFloat) -> CGFloat {
		if isPresentedAsSheet { return 16 }
		let tabBarBottomPadding = safeAreaBottom < 10 ? max(100, safeAreaBottom + 20) : max(80, safeAreaBottom + 20)
		let tabBarOverlap = tabBarBottomPadding + 72 - 92
		return tabBarOverlap + 12
	}

	private var profileSection: some View {
		VStack(spacing: 16) {
			// Profile picture with glow effect
			ZStack {
				// Glow effect circles
				Group {
					Circle()
						.fill(Color.yellow.opacity(0.4))
						.frame(width: 60, height: 60)
						.blur(radius: 18)
						.offset(x: 8, y: -18)

					Circle()
						.fill(Color.pink.opacity(0.4))
						.frame(width: 60, height: 60)
						.blur(radius: 18)
						.offset(x: -9, y: 0)

					Circle()
						.fill(Color.blue.opacity(0.4))
						.frame(width: 60, height: 60)
						.blur(radius: 18)
						.offset(x: 8, y: 0)

					Circle()
						.fill(Color.green.opacity(0.4))
						.frame(width: 60, height: 60)
						.blur(radius: 18)
						.offset(x: -9, y: -18)
				}

				// Profile picture
				if let profilePicture = user.profilePicture {
					AsyncImage(url: URL(string: profilePicture)) { image in
						image
							.resizable()
							.scaledToFill()
							.frame(width: 67, height: 67)
							.clipShape(Circle())
					} placeholder: {
						Circle()
							.fill(Color.gray.opacity(0.3))
							.frame(width: 67, height: 67)
							.overlay(
								Image(systemName: "person.fill")
									.font(.system(size: 30))
									.foregroundColor(.gray)
							)
					}
				} else {
					Circle()
						.fill(Color.gray.opacity(0.3))
						.frame(width: 67, height: 67)
						.overlay(
							Image(systemName: "person.fill")
								.font(.system(size: 30))
								.foregroundColor(.gray)
						)
				}
			}
			.frame(width: 120, height: 120)

			// User info text
			VStack(spacing: 2) {
				Text(
					"Adding \(FormatterService.shared.formatName(user: user)) to \(selectedActivityTypes.count) activity types"
				)
				.font(.onestSemiBold(size: 16))
				.foregroundColor(universalAccentColor)

				Text(selectedActivityTypesText)
					.font(.onestRegular(size: 12))
					.foregroundColor(figmaBlack400)
			}
		}
	}

	private var selectedActivityTypesText: String {
		let titles = viewModel.sortedActivityTypes
			.filter { selectedActivityTypes.contains($0.id) }
			.map(\.title)
		if titles.isEmpty {
			return "No activity types selected"
		}
		switch titles.count {
		case 1: return titles[0]
		case 2: return "\(titles[0]) and \(titles[1])"
		default: return titles.dropLast().joined(separator: ", ") + ", and " + (titles.last ?? "")
		}
	}

	private var activityTypeGrid: some View {
		LazyVGrid(
			columns: [
				GridItem(.fixed(116), spacing: 8),
				GridItem(.fixed(116), spacing: 8),
				GridItem(.fixed(116), spacing: 8),
			],
			spacing: 10
		) {
			ForEach(viewModel.sortedActivityTypes, id: \.id) { activityType in
				ActivityTypeCard(
					activityTypeDTO: activityType,
					isSelected: selectedActivityTypes.contains(activityType.id),
					onTap: {
						toggleSelection(for: activityType)
					}
				)
			}

			CreateNewActivityTypeCard(onCreateNew: {
				activityTypeIdsBeforeCreate = Set(viewModel.activityTypes.map(\.id))
				showCreateActivityType = true
			})
		}
	}

	private var saveButton: some View {
		Button(action: {
			// Handle save action
			Task {
				await saveSelectedActivityTypes()
			}
		}) {
			Text(viewModel.isLoading ? "Saving..." : "Save")
				.font(.onestBold(size: 16))
				.foregroundColor(.white)
				.frame(maxWidth: .infinity)
				.frame(height: 56)
				.background(universalSecondaryColor)
				.cornerRadius(16)
		}
		.disabled(selectedActivityTypes.isEmpty || viewModel.isLoading)
		.opacity(selectedActivityTypes.isEmpty || viewModel.isLoading ? 0.6 : 1.0)
	}

	private func toggleSelection(for activityType: ActivityTypeDTO) {
		if selectedActivityTypes.contains(activityType.id) {
			selectedActivityTypes.remove(activityType.id)
		} else {
			selectedActivityTypes.insert(activityType.id)
		}
	}

	private func saveSelectedActivityTypes() async {
		let success = await viewModel.addUserToActivityTypes(user, selectedActivityTypeIds: selectedActivityTypes)

		await MainActor.run {
			if success {
				presentationMode.wrappedValue.dismiss()
			}
			// If not successful, the error message will be shown in the UI
			// The viewModel.errorMessage will be displayed to the user
		}
	}
}

// ViewModel for managing activity types
@MainActor
final class AddToActivityTypeViewModel: ObservableObject {
	@Published var activityTypes: [ActivityTypeDTO] = []
	@Published var isLoading = false
	@Published var errorMessage: String?

	private let dataService: DataService
	private let userId: UUID

	init(userId: UUID? = nil, dataService: DataService? = nil) {
		self.userId = userId ?? UserAuthViewModel.shared.spawnUser?.id ?? UUID()
		self.dataService = dataService ?? DataService.shared
	}

	func loadActivityTypes(forceRefresh: Bool = false) async {
		isLoading = true
		errorMessage = nil

		// Use DataService to fetch activity types
		let result: DataResult<[ActivityTypeDTO]> = await dataService.read(
			.activityTypes(userId: userId),
			cachePolicy: forceRefresh ? .apiOnly : .cacheFirst(backgroundRefresh: true)
		)

		switch result {
		case .success(let fetchedTypes, _):
			self.activityTypes = fetchedTypes
			self.isLoading = false

		case .failure(let error):
			self.errorMessage = "Failed to load activity types: \(ErrorFormattingService.shared.formatError(error))"
			self.isLoading = false
		}
	}

	/// Activity types sorted with pinned first, then alphabetically by title.
	var sortedActivityTypes: [ActivityTypeDTO] {
		activityTypes.sorted { first, second in
			if first.isPinned != second.isPinned { return first.isPinned }
			return first.title.localizedCaseInsensitiveCompare(second.title) == .orderedAscending
		}
	}

	func addUserToActivityTypes(_ userToAdd: Nameable, selectedActivityTypeIds: Set<UUID>) async -> Bool {
		isLoading = true
		errorMessage = nil

		defer {
			isLoading = false
		}

		// Create updated activity types with the user added
		var updatedTypes: [ActivityTypeDTO] = []

		for activityType in activityTypes {
			if selectedActivityTypeIds.contains(activityType.id) {
				// Convert Nameable to MinimalFriendDTO
				let minimalFriend: MinimalFriendDTO
				if let existingMinimal = userToAdd as? MinimalFriendDTO {
					minimalFriend = existingMinimal
				} else if let baseUser = userToAdd as? BaseUserDTO {
					minimalFriend = MinimalFriendDTO.from(baseUser)
				} else {
					// Create a MinimalFriendDTO from the Nameable properties
					minimalFriend = MinimalFriendDTO(
						id: userToAdd.id,
						username: userToAdd.username,
						name: userToAdd.name,
						profilePicture: userToAdd.profilePicture
					)
				}

				// Add user to associated friends if not already present
				if !activityType.associatedFriends.contains(where: { $0.id == minimalFriend.id }) {
					let updatedActivityType = ActivityTypeDTO(
						id: activityType.id,
						title: activityType.title,
						icon: activityType.icon,
						associatedFriends: activityType.associatedFriends + [minimalFriend],
						orderNum: activityType.orderNum,
						isPinned: activityType.isPinned
					)
					updatedTypes.append(updatedActivityType)
				}
			}
		}

		if !updatedTypes.isEmpty {
			let batchUpdateDTO = BatchActivityTypeUpdateDTO(
				updatedActivityTypes: updatedTypes,
				deletedActivityTypeIds: []
			)

			// Use DataService with WriteOperationType
			let operationType = WriteOperationType.batchUpdateActivityTypes(userId: userId, update: batchUpdateDTO)
			let result: DataResult<[ActivityTypeDTO]> = await dataService.write(operationType, body: batchUpdateDTO)

			switch result {
			case .success(let updatedActivityTypesReturned, _):
				self.activityTypes = updatedActivityTypesReturned
				return true

			case .failure(let error):
				self.errorMessage = "Failed to save activity types: \(ErrorFormattingService.shared.formatError(error))"
				return false
			}
		}

		return true
	}
}

#Preview {
	AddToActivityTypeView(user: BaseUserDTO.alexRivera)
}
