import SwiftUI

struct ActivityDateTimeView: View {
	@Binding var selectedHour: Int
	@Binding var selectedMinute: Int
	@Binding var isAM: Bool
	@Binding var activityTitle: String
	@Binding var selectedDuration: ActivityDuration
	let onNext: () -> Void
	let onBack: (() -> Void)?

	// Access to the view model to update selectedDate
	var viewModel = ActivityCreationViewModel.shared

	// Environment for color scheme detection
	@Environment(\.colorScheme) private var colorScheme

	// State for day selection - initialize safely
	@State private var selectedDay: DayOption = .today
	@StateObject private var keyboardOverlap = KeyboardOverlapHeight()

	// State for tomorrow's default time
	@State private var tomorrowHour: Int = 10
	@State private var tomorrowMinute: Int = 45
	@State private var tomorrowIsAM: Bool = false

	// Validation state
	@State private var showTitleError: Bool = false

	// State for comprehensive changes confirmation
	@State private var showSaveConfirmation: Bool = false

	// Inline hours/minutes wheel for a length other than the presets
	@State private var showCustomDurationWheel: Bool = false
	@State private var lastCustomMinutes: Int = ActivityDuration.defaultCustomMinutes
	@State private var customMinutePickerReset = 0
	private let customHourOptions = Array(0...23)

	// Available options for the pickers
	private let hours = Array(1...12)
	private let minutes = [0, 15, 30, 45]
	private let amPmOptions = ["AM", "PM"]

	enum DayOption: Hashable {
		case yesterday
		case today
		case tomorrow
		case original(Date)

		var title: String {
			switch self {
			case .yesterday: return "Yesterday"
			case .today: return "Today"
			case .tomorrow: return "Tomorrow"
			case .original(let date):
				let formatter = DateFormatter()
				let sameYear = Calendar.current.isDate(date, equalTo: Date(), toGranularity: .year)
				formatter.setLocalizedDateFormatFromTemplate(sameYear ? "MMMd" : "MMMdyy")
				return formatter.string(from: date)
			}
		}

		// Only show options that make sense based on current context
		@MainActor
		static var availableOptions: [DayOption] {
			let calendar = Calendar.current
			let now = Date()
			let viewModel = ActivityCreationViewModel.shared

			var options: [DayOption] = [.today, .tomorrow]

			// Keep an existing activity's scheduled day available while editing.
			guard viewModel.isEditingExistingActivity,
				let activityDate = viewModel.originalDate
			else {
				return options
			}

			guard let yesterday = calendar.date(byAdding: .day, value: -1, to: now) else {
				return options
			}

			let activityDay = calendar.startOfDay(for: activityDate)
			let yesterdayDay = calendar.startOfDay(for: yesterday)

			if activityDay == yesterdayDay {
				options.insert(.yesterday, at: 0)
			} else if !calendar.isDateInToday(activityDate) && !calendar.isDateInTomorrow(activityDate) {
				options.insert(.original(activityDay), at: 0)
			}

			// Ensure we always return at least one option to prevent crashes
			return options.isEmpty ? [.today] : options
		}
	}

	// MARK: - Adaptive Colors

	private var pickerBackgroundColor: Color {
		switch colorScheme {
		case .dark:
			return Color(red: 0.15, green: 0.15, blue: 0.15)
		case .light:
			return .white
		@unknown default:
			return .white
		}
	}

	private var pickerTextColor: Color {
		switch colorScheme {
		case .dark:
			return .white
		case .light:
			return Color(red: 0.11, green: 0.11, blue: 0.11)
		@unknown default:
			return Color(red: 0.11, green: 0.11, blue: 0.11)
		}
	}

	private var separatorColor: Color {
		switch colorScheme {
		case .dark:
			return Color.white.opacity(0.3)
		case .light:
			return Color(red: 0.52, green: 0.49, blue: 0.49)
		@unknown default:
			return Color(red: 0.52, green: 0.49, blue: 0.49)
		}
	}

	private var headerTextColor: Color {
		switch colorScheme {
		case .dark:
			return .white
		case .light:
			return Color(red: 0.11, green: 0.11, blue: 0.11)
		@unknown default:
			return Color(red: 0.11, green: 0.11, blue: 0.11)
		}
	}

	private var secondaryTextColor: Color {
		switch colorScheme {
		case .dark:
			return Color.white.opacity(0.7)
		case .light:
			return Color(red: 0.52, green: 0.49, blue: 0.49)
		@unknown default:
			return Color(red: 0.52, green: 0.49, blue: 0.49)
		}
	}

	private var textFieldBackgroundColor: Color {
		switch colorScheme {
		case .dark:
			return Color(red: 0.15, green: 0.15, blue: 0.15)
		case .light:
			return .white
		@unknown default:
			return .white
		}
	}

	private var textFieldBorderColor: Color {
		switch colorScheme {
		case .dark:
			return Color.white.opacity(0.3)
		case .light:
			return Color(red: 0.52, green: 0.49, blue: 0.49)
		@unknown default:
			return Color(red: 0.52, green: 0.49, blue: 0.49)
		}
	}

	private var titleLabelColor: Color {
		switch colorScheme {
		case .dark:
			return .white
		case .light:
			return Color(red: 0.15, green: 0.14, blue: 0.14)
		@unknown default:
			return Color(red: 0.15, green: 0.14, blue: 0.14)
		}
	}

	private var stepIndicatorInactiveColor: Color {
		switch colorScheme {
		case .dark:
			return Color.white.opacity(0.3)
		case .light:
			return Color(red: 0.88, green: 0.85, blue: 0.85)
		@unknown default:
			return Color(red: 0.88, green: 0.85, blue: 0.85)
		}
	}

	// MARK: - Picker Views

	private var dayPickerView: some View {
		let availableOptions = DayOption.availableOptions
		let safeSelectedDay = availableOptions.contains(selectedDay) ? selectedDay : (availableOptions.first ?? .today)

		return Picker(
			"Day",
			selection: Binding(
				get: { safeSelectedDay },
				set: { newValue in
					selectedDay = newValue
				}
			)
		) {
			ForEach(availableOptions, id: \.self) { day in
				Text(day.title)
					.font(Font.custom("Onest", size: 22))
					.foregroundColor(pickerTextColor)
					.tag(day)
			}
		}
		.pickerStyle(.wheel)
		.frame(width: 130)
		.clipped()
		.onChange(of: selectedDay) {
			if selectedDay == .tomorrow {
				selectedHour = tomorrowHour
				selectedMinute = validateMinuteForPicker(tomorrowMinute)
				isAM = tomorrowIsAM
			}
			updateSelectedDate()
			syncCurrentValuesToViewModel()
			// Validate time in real-time when day changes
			Task {
				await viewModel.validateActivityForm()
			}
		}
		.onAppear {
			// Ensure selectedDay is valid when the picker appears
			let currentOptions = DayOption.availableOptions
			if !currentOptions.contains(selectedDay) {
				selectedDay = currentOptions.first ?? .today
			}
		}
	}

	private var hourPickerView: some View {
		Picker("Hour", selection: $selectedHour) {
			ForEach(hours, id: \.self) { h in
				Text("\(h)")
					.font(.custom("Onest", size: 26))
					.foregroundColor(pickerTextColor)
					.tag(h)
			}
		}
		.pickerStyle(.wheel)
		.frame(width: 50)
		.clipped()
		.onChange(of: selectedHour) {
			if selectedDay == .tomorrow {
				tomorrowHour = selectedHour
			}
			updateSelectedDate()
			syncCurrentValuesToViewModel()
			// Validate time in real-time
			Task {
				await viewModel.validateActivityForm()
			}
		}
	}

	private var minutePickerView: some View {
		Picker(
			"Minute",
			selection: Binding(
				get: {
					// Ensure the selected minute is always valid for the picker
					return minutes.contains(selectedMinute) ? selectedMinute : validateMinuteForPicker(selectedMinute)
				},
				set: { newValue in
					selectedMinute = newValue
				}
			)
		) {
			ForEach(minutes, id: \.self) { m in
				Text(String(format: "%02d", m))
					.font(.custom("Onest", size: 26))
					.foregroundColor(pickerTextColor)
					.tag(m)
			}
		}
		.pickerStyle(.wheel)
		.frame(width: 60)
		.clipped()
		.onChange(of: selectedMinute) {
			if selectedDay == .tomorrow {
				tomorrowMinute = selectedMinute
			}
			updateSelectedDate()
			syncCurrentValuesToViewModel()
			// Validate time in real-time
			Task {
				await viewModel.validateActivityForm()
			}
		}
	}

	private var amPmPickerView: some View {
		Picker("AM/PM", selection: $isAM) {
			Text("AM")
				.font(.custom("Onest", size: 26))
				.foregroundColor(pickerTextColor)
				.tag(true)
			Text("PM")
				.font(.custom("Onest", size: 26))
				.foregroundColor(pickerTextColor)
				.tag(false)
		}
		.pickerStyle(.wheel)
		.frame(width: 60)
		.clipped()
		.onChange(of: isAM) {
			if selectedDay == .tomorrow {
				tomorrowIsAM = isAM
			}
			updateSelectedDate()
			syncCurrentValuesToViewModel()
			// Validate time in real-time
			Task {
				await viewModel.validateActivityForm()
			}
		}
	}

	private func selectDuration(_ duration: ActivityDuration) {
		selectedDuration = duration
		viewModel.selectedDuration = duration
		syncCurrentValuesToViewModel()
		// Validate time in real-time when duration changes
		Task {
			await viewModel.validateActivityForm()
		}
	}

	private func durationButton(for duration: ActivityDuration) -> some View {
		durationChip(title: duration.title, isSelected: selectedDuration == duration) {
			selectDuration(duration)
		}
	}

	/// Chip on the line under the presets (like the Confirm step's participant "Custom" chip).
	/// Selecting it shows the hours/minutes wheel; tapping it again hides the wheel.
	private var customDurationButton: some View {
		durationChip(
			title: selectedDuration.isCustom ? selectedDuration.title : "Custom",
			isSelected: selectedDuration.isCustom
		) {
			if selectedDuration.isCustom {
				showCustomDurationWheel.toggle()
			} else {
				selectDuration(.custom(minutes: lastCustomMinutes))
				showCustomDurationWheel = true
			}
		}
	}

	private var customDurationMinutes: Int {
		selectedDuration.isCustom ? (selectedDuration.minutes ?? lastCustomMinutes) : lastCustomMinutes
	}

	private func setCustomDuration(hours: Int, minutes: Int) {
		// A zero-length activity isn't allowed, so 0 hr 00 min moves to 15 min
		if hours == 0 && minutes == 0 && customDurationMinutes == 15 {
			// The validated value stays 15, so UIKit needs a new picker to undo its rejected 00 selection.
			customMinutePickerReset += 1
		}
		let total = max(hours * 60 + minutes, 15)
		lastCustomMinutes = total
		selectDuration(.custom(minutes: total))
	}

	/// Hours (0–23) and quarter-hour minutes, styled like the time picker above
	private var customDurationWheel: some View {
		let hoursBinding = Binding(
			get: { min(customDurationMinutes / 60, 23) },
			set: { setCustomDuration(hours: $0, minutes: (customDurationMinutes % 60) / 15 * 15) }
		)
		let minutesBinding = Binding(
			get: { (customDurationMinutes % 60) / 15 * 15 },
			set: { setCustomDuration(hours: min(customDurationMinutes / 60, 23), minutes: $0) }
		)

		return ZStack {
			Rectangle()
				.fill(pickerBackgroundColor)
				.cornerRadius(12)

			HStack(spacing: 10) {
				Picker("Hours", selection: hoursBinding) {
					ForEach(customHourOptions, id: \.self) { hour in
						Text("\(hour)")
							.font(.custom("Onest", size: 26))
							.foregroundColor(pickerTextColor)
							.tag(hour)
					}
				}
				.pickerStyle(.wheel)
				.frame(width: 60)
				.clipped()

				Text("hr")
					.font(.custom("Onest", size: 22))
					.foregroundColor(pickerTextColor)

				Picker("Minutes", selection: minutesBinding) {
					ForEach(minutes, id: \.self) { minute in
						Text(String(format: "%02d", minute))
							.font(.custom("Onest", size: 26))
							.foregroundColor(pickerTextColor)
							.tag(minute)
					}
				}
				.pickerStyle(.wheel)
				.id(customMinutePickerReset)
				.frame(width: 60)
				.clipped()

				Text("min")
					.font(.custom("Onest", size: 22))
					.foregroundColor(pickerTextColor)
			}

			// Separator lines above and below the selected row, as on the time picker
			ZStack {
				Rectangle()
					.fill(separatorColor)
					.frame(height: 0.31)
					.offset(y: -19.5)
				Rectangle()
					.fill(separatorColor)
					.frame(height: 0.31)
					.offset(y: 19.5)
			}
			.allowsHitTesting(false)
		}
		.frame(height: 180)
	}

	private func durationChip(
		title: String, isSelected: Bool, action: @escaping () -> Void
	) -> some View {
		let borderColor = isSelected ? Color(hex: colorsIndigo500) : secondaryTextColor

		return Button(action: action) {
			// Size the label for its bold (selected) weight so selecting it doesn't
			// change the button width and shift the row
			Text(title)
				.font(.custom("Onest", size: 16).weight(.bold))
				.hidden()
				.overlay(
					Text(title)
						.font(.custom("Onest", size: 16).weight(isSelected ? .bold : .medium))
						.foregroundColor(isSelected ? borderColor : secondaryTextColor)
				)
				.padding(.horizontal, 10)
				.padding(.vertical, 12)
				.fixedSize(horizontal: true, vertical: false)
				.background(durationButtonBackground(isSelected: isSelected, borderColor: borderColor))
				.contentShape(RoundedRectangle(cornerRadius: 12))
		}
		.buttonStyle(PlainButtonStyle())
	}

	private func durationButtonBackground(isSelected: Bool, borderColor: Color) -> some View {
		RoundedRectangle(cornerRadius: 12)
			.fill(.clear)
			.overlay(
				RoundedRectangle(cornerRadius: 12)
					.stroke(borderColor, lineWidth: isSelected ? 2 : 1)
			)
	}

	var body: some View {
		VStack(spacing: 0) {
			// Header (Friend Requests style) - Pinned at top
			VStack(spacing: 0) {
				if let onBack = onBack {
					HStack {
						ActivityBackButton {
							// Sync current values to view model before checking changes
							// Check for local changes before syncing
							let hasLocalChanges = hasAnyLocalChanges()

							if hasLocalChanges {
								showSaveConfirmation = true
							} else {
								onBack()
							}
						}

						Spacer()

						Text("What time?")
							.font(.onestSemiBold(size: 20))
							.foregroundColor(headerTextColor)

						Spacer()

						// Invisible chevron to balance the back button
						Image(systemName: "chevron.left")
							.font(.system(size: 20, weight: .semibold))
							.foregroundColor(.clear)
					}
					.padding(.horizontal, screenEdgePadding())
					.padding(.vertical, 12)
				} else {
					HStack {
						// Invisible chevron to balance layout when no back
						Image(systemName: "chevron.left")
							.font(.onestSemiBold(size: 20))
							.foregroundColor(.clear)
						Spacer()
						Text("What time?")
							.font(.onestSemiBold(size: 20))
							.foregroundColor(headerTextColor)
						Spacer()
						Image(systemName: "chevron.left")
							.font(.onestSemiBold(size: 20))
							.foregroundColor(.clear)
					}
					.padding(.horizontal, screenEdgePadding())
					.padding(.vertical, 12)
				}
				Text("Set a time for your Activity")
					.font(.custom("Onest", size: 16))
					.foregroundColor(secondaryTextColor)
			}
			.background(universalBackgroundColor)

			ScrollView {
				VStack(spacing: 0) {
					// Time Picker Section - Updated to match Figma design
					VStack(spacing: 0) {
						ZStack {
							// Background
							Rectangle()
								.fill(pickerBackgroundColor)
								.frame(height: 265)
								.cornerRadius(12)

							// Horizontal separator lines
							VStack(spacing: 0) {
								Rectangle()
									.fill(separatorColor)
									.frame(height: 0.31)
									.offset(y: -18.25)
								Rectangle()
									.fill(separatorColor)
									.frame(height: 0.31)
									.offset(y: 20.5)
							}

							// Picker content
							HStack(spacing: 10) {
								dayPickerView
								hourPickerView
								minutePickerView
								amPmPickerView
							}
							.offset(x: 4, y: 1.13)
						}
						.frame(height: 265)
					}
					.padding(.top, 4)
					.padding(.bottom, 4)

					// Title Section
					VStack(alignment: .leading, spacing: 6) {
						HStack {
							Text("Title")
								.font(.custom("Onest", size: 16))
								.foregroundColor(showTitleError ? .red : titleLabelColor)

							if showTitleError {
								Text("*")
									.font(.custom("Onest", size: 16))
									.foregroundColor(.red)
							}
							Spacer()
						}

						TextField("Enter Activity Title", text: $activityTitle)
							.font(.custom("Onest", size: 16))
							.foregroundColor(secondaryTextColor)
							.padding(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
							.background(
								RoundedRectangle(cornerRadius: 8)
									.fill(textFieldBackgroundColor)
									.overlay(
										RoundedRectangle(cornerRadius: 8)
											.inset(by: 0.5)
											.stroke(showTitleError ? .red : textFieldBorderColor, lineWidth: 1)
									)
							)
							.onChange(of: activityTitle) { _, newValue in
								// Update the activity title in the view model
								viewModel.activity.title = newValue.isEmpty ? nil : newValue
								// Hide error when user starts typing
								if !newValue.trimmingCharacters(in: .whitespaces).isEmpty {
									showTitleError = false
								}
								syncCurrentValuesToViewModel()
							}

						if showTitleError {
							Text("Activity title is required")
								.font(.custom("Onest", size: 12))
								.foregroundColor(.red)
						}

					}
					.padding(.horizontal, screenEdgePadding())
					.padding(.bottom, 24)

					// Activity Duration Section
					VStack(alignment: .leading, spacing: 12) {
						HStack {
							Text("Activity Duration")
								.font(.custom("Onest", size: 16).weight(.medium))
								.foregroundColor(titleLabelColor)
							Spacer()
						}

						// Duration buttons - horizontal layout with Figma styling, spaced out
						// to span the same width as the Title field
						HStack(spacing: 0) {
							ForEach(Array(ActivityDuration.presets.enumerated()), id: \.element) { index, duration in
								if index > 0 {
									Spacer(minLength: 8)
								}
								durationButton(for: duration)
							}
						}

						HStack {
							customDurationButton
							Spacer()
						}

						if selectedDuration.isCustom && showCustomDurationWheel {
							customDurationWheel
						}
					}
					.padding(.horizontal, screenEdgePadding())
					.padding(.bottom, 50)

					if !viewModel.timeValidationMessage.isEmpty {
						Text(viewModel.timeValidationMessage)
							.font(.custom("Onest", size: 12))
							.foregroundColor(.red)
							.padding(.horizontal, screenEdgePadding())
							.padding(.bottom, 8)
					}

					// Next Step Button
					Enhanced3DButton(title: "Next Step (Location)") {
						print("🔍 DEBUG: Next Step button tapped in ActivityDateTimeView")
						let trimmedTitle = activityTitle.trimmingCharacters(in: .whitespaces)
						if trimmedTitle.isEmpty {
							showTitleError = true
							return
						}
						showTitleError = false

						print("🔍 DEBUG: About to sync current values to view model")
						// Sync current values and validate time
						syncCurrentValuesToViewModel()
						print("🔍 DEBUG: Synced values, starting validation task")
						Task {
							print("🔍 DEBUG: Inside validation task")
							await viewModel.validateActivityForm()
							print("🔍 DEBUG: Validation completed, about to run on MainActor")

							await MainActor.run {
								print("🔍 DEBUG: On MainActor, isTimeValid: \(viewModel.isTimeValid)")
								if viewModel.isTimeValid {
									print("🔍 DEBUG: Time is valid, calling onNext()")
									onNext()
									print("🔍 DEBUG: onNext() completed")
								}
								// If time is invalid, the error message will be displayed
							}
						}
					}
					.padding(.horizontal, screenEdgePadding())

					// Step indicators
					StepIndicatorView(currentStep: 1, totalSteps: 3)
						.padding(.top, 16)
						// The floating tab bar covers the bottom of this screen, so leave room to scroll
						// the Next button above it (it was hidden with the custom duration wheel open)
						.padding(.bottom, 80)
				}
			}
			.keyboardOverlapPadding(keyboardOverlap)
		}
		.background(universalBackgroundColor)
		.onAppear {
			initializeDateAndTime()
		}
		.alert("Save All Changes?", isPresented: $showSaveConfirmation) {
			Button("Don't Save", role: .destructive) {
				// Reset to original values and go back without saving
				viewModel.resetToOriginalValues()
				onBack?()
			}
			Button("Save All Changes") {
				// Save changes by calling onNext to proceed through the flow
				let trimmedTitle = activityTitle.trimmingCharacters(in: .whitespaces)
				if trimmedTitle.isEmpty {
					showTitleError = true
					return
				}
				showTitleError = false
				syncCurrentValuesToViewModel()

				// For editing flow, we need to save ALL changes and close the flow
				// This means updating the activity with all the accumulated changes
				Task {
					await viewModel.updateActivity()
					await MainActor.run {
						onBack?()
					}
				}
			}
			Button("Cancel", role: .cancel) {
				// Stay on the current screen
			}
		} message: {
			Text("You have unsaved changes.")
		}
	}

	// MARK: - Helper Methods

	// Helper function to validate minute values for picker compatibility
	private func validateMinuteForPicker(_ minute: Int) -> Int {
		return minutes.min(by: { abs($0 - minute) < abs($1 - minute) }) ?? 0
	}

	private func hasAnyLocalChanges() -> Bool {
		guard viewModel.isEditingExistingActivity else { return false }

		// Check title changes
		let currentTitle = activityTitle.trimmingCharacters(in: .whitespaces)
		let originalTitle = viewModel.originalTitle?.trimmingCharacters(in: .whitespaces) ?? ""
		if currentTitle != originalTitle {
			return true
		}

		// Check other changes using view model's computed properties
		// But first sync the current values to make sure they're up to date
		syncCurrentValuesToViewModel()

		return viewModel.dateChanged || viewModel.durationChanged || viewModel.locationChanged
	}

	private func syncCurrentValuesToViewModel() {
		print("🔍 DEBUG: syncCurrentValuesToViewModel started")
		// Update activity title
		let trimmedTitle = activityTitle.trimmingCharacters(in: .whitespaces)
		viewModel.activity.title = trimmedTitle.isEmpty ? nil : trimmedTitle
		print("🔍 DEBUG: Set activity title to: '\(viewModel.activity.title ?? "nil")'")

		// Update selected date
		print("🔍 DEBUG: About to update selected date")
		updateSelectedDate()
		print("🔍 DEBUG: Updated selected date to: \(viewModel.selectedDate)")

		// Update duration
		viewModel.selectedDuration = selectedDuration
		print("🔍 DEBUG: Set duration to: \(selectedDuration)")
		print("🔍 DEBUG: syncCurrentValuesToViewModel completed")
	}

	private func updateSelectedDate() {
		print("🔍 DEBUG: updateSelectedDate started")
		let calendar = Calendar.current
		let now = Date()

		print(
			"🔍 DEBUG: selectedDay: \(selectedDay), selectedHour: \(selectedHour), selectedMinute: \(selectedMinute), isAM: \(isAM)"
		)

		// Get the base date (today or tomorrow)
		let baseDate: Date
		switch selectedDay {
		case .original(let date):
			baseDate = date
		case .yesterday:
			baseDate = calendar.date(byAdding: .day, value: -1, to: now) ?? now
		case .today:
			baseDate = now
		case .tomorrow:
			baseDate = calendar.date(byAdding: .day, value: 1, to: now) ?? now
		}

		print("🔍 DEBUG: baseDate: \(baseDate)")

		// Convert 12-hour to 24-hour format
		let hour24 = isAM ? (selectedHour == 12 ? 0 : selectedHour) : (selectedHour == 12 ? 12 : selectedHour + 12)
		print("🔍 DEBUG: hour24: \(hour24)")

		var dateComponents = calendar.dateComponents([.year, .month, .day], from: baseDate)
		dateComponents.hour = hour24
		dateComponents.minute = selectedMinute
		dateComponents.second = 0

		print("🔍 DEBUG: dateComponents: \(dateComponents)")

		if let finalDate = calendar.date(from: dateComponents) {
			print("🔍 DEBUG: Setting viewModel.selectedDate to: \(finalDate)")
			viewModel.selectedDate = finalDate
		} else {
			print("🔍 DEBUG: Failed to create finalDate from dateComponents")
		}
		print("🔍 DEBUG: updateSelectedDate completed")
	}

	private func initializeDateAndTime() {
		// Set initial duration in view model
		viewModel.selectedDuration = selectedDuration
		if selectedDuration.isCustom, let minutes = selectedDuration.minutes {
			lastCustomMinutes = minutes
		}

		// Set initial title if not empty
		if !activityTitle.isEmpty {
			viewModel.activity.title = activityTitle
		}

		// Restore both edits and a creation draft returning from Location. Seed the
		// tomorrow values before changing the day so onChange preserves its time.
		let restoredDay = determineDayOptionFromActivityDate()
		if restoredDay == .tomorrow {
			tomorrowHour = selectedHour
			tomorrowMinute = validateMinuteForPicker(selectedMinute)
			tomorrowIsAM = isAM
		}
		selectedDay = restoredDay

		// Ensure selectedDay is valid for the current available options
		let currentOptions = DayOption.availableOptions
		if !currentOptions.contains(selectedDay) {
			selectedDay = currentOptions.first ?? .today
		}

		// Update the selected date with initial values
		updateSelectedDate()
	}

	private func determineDayOptionFromActivityDate() -> DayOption {
		guard let activityDate = viewModel.selectedDate != Date() ? viewModel.selectedDate : viewModel.originalDate
		else {
			return .today
		}

		let calendar = Calendar.current
		let now = Date()

		let activityDay = calendar.startOfDay(for: activityDate)
		let today = calendar.startOfDay(for: now)
		let yesterday = calendar.startOfDay(for: calendar.date(byAdding: .day, value: -1, to: now) ?? now)
		let tomorrow = calendar.startOfDay(for: calendar.date(byAdding: .day, value: 1, to: now) ?? now)

		if activityDay == yesterday {
			return .yesterday
		} else if activityDay == today {
			return .today
		} else if activityDay == tomorrow {
			return .tomorrow
		} else {
			return .original(activityDay)
		}
	}
}

@available(iOS 17, *)
#Preview {
	@Previewable @State var selectedHour: Int = 9
	@Previewable @State var selectedMinute: Int = 30
	@Previewable @State var isAM: Bool = true
	@Previewable @State var activityTitle: String = "Morning Coffee"
	@Previewable @State var selectedDuration: ActivityDuration = .oneHour
	@Previewable @ObservedObject var appCache = AppCache.shared

	ActivityDateTimeView(
		selectedHour: $selectedHour,
		selectedMinute: $selectedMinute,
		isAM: $isAM,
		activityTitle: $activityTitle,
		selectedDuration: $selectedDuration,
		onNext: {
			print("Next step tapped")
		},
		onBack: {
			print("Back tapped")
		}
	)
	.environmentObject(appCache)
}
