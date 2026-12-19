//
//  FeedbackView.swift
//  Spawn-App-iOS-SwiftUI
//
//  Created by Claude on 2025-02-18.
//

import PhotosUI
import SwiftUI

// MARK: - Main Feedback View
struct FeedbackView: View {
	@State private var viewModel: FeedbackViewModel
	@Environment(\.dismiss) private var dismiss
	@Environment(\.colorScheme) private var colorScheme

	@State private var selectedType: FeedbackType = .GENERAL_FEEDBACK
	@State private var message: String = ""
	@State private var selectedItem: PhotosPickerItem?
	@State private var selectedImage: UIImage?
	@State private var isTextFieldFocused: Bool = false
	@State private var showYourFeedback = false
	@StateObject private var keyboardOverlap = KeyboardOverlapHeight()

	let userId: UUID?
	let email: String?

	init(userId: UUID?, email: String?, dataService: DataService = DataService.shared) {
		self.userId = userId
		self.email = email
		_viewModel = State(wrappedValue: FeedbackViewModel(dataService: dataService))
	}

	var body: some View {
		VStack(spacing: 0) {
			// Header
			headerView

			// Content
			ScrollView {
				VStack(spacing: 24) {
					// Feedback type selector
					FeedbackTypeSelector(selectedType: $selectedType)
						.padding(.top, 10)

					// Message input
					MessageInputView(message: $message, isFocused: $isTextFieldFocused)

					// Image picker
					ImagePickerView(selectedItem: $selectedItem, selectedImage: $selectedImage)
						.onChange(of: selectedItem) { _, newItem in
							loadTransferable(from: newItem)
						}

					// Submit button
					SubmitButtonView(
						viewModel: viewModel,
						message: message,
						onSubmit: {
							Task {
								await viewModel.submitFeedback(
									type: selectedType,
									message: message,
									userId: userId,
									image: selectedImage
								)
							}
						}
					)
					.padding(.vertical, 10)

					// Success/Error message
					FeedbackStatusView(
						viewModel: viewModel,
						onSuccess: { dismiss() },
						onSeeFeedback: { showYourFeedback = true }
					)

					// Past feedback and where it stands
					YourFeedbackLinkRow { showYourFeedback = true }

					Spacer(minLength: 30)
				}
				.padding(.horizontal)
				.padding(.top, 10)
				.onTapGesture {
					if isTextFieldFocused {
						isTextFieldFocused = false
					}
				}
			}
			// The tab bar container ignores the keyboard safe area, so shrink the scroll view by hand
			// to keep Submit reachable (by scrolling) while the keyboard is up.
			.keyboardOverlapPadding(keyboardOverlap)
		}
		.background(universalBackgroundColor)
		.navigationBarHidden(true)
		.ignoresSafeArea(.keyboard, edges: .bottom)  // Prevent keyboard from pushing header up
		.navigationDestination(isPresented: $showYourFeedback) {
			YourFeedbackView()
		}
		.onChange(of: showYourFeedback) { wasShowing, isShowing in
			// Coming back from the list after sending something: the form is done, so go on back to Settings.
			if wasShowing, !isShowing, viewModel.successMessage != nil {
				dismiss()
			}
		}
	}

	private var headerView: some View {
		HStack {
			UnifiedBackButton {
				dismiss()
			}

			Spacer()

			Text("Send Feedback")
				.font(.onestSemiBold(size: 20))
				.foregroundColor(universalAccentColor)

			Spacer()

			// Invisible chevron to balance the back button
			Image(systemName: "chevron.left")
				.font(.system(size: 20, weight: .semibold))
				.foregroundColor(.clear)
		}
		.padding(.horizontal, 25)
		.padding(.vertical, 12)
	}

	private func loadTransferable(from item: PhotosPickerItem?) {
		guard let item = item else { return }

		item.loadTransferable(type: Data.self) { result in
			DispatchQueue.main.async {
				switch result {
				case .success(let data):
					if let unwrappedData = data {
						if let image = UIImage(data: unwrappedData) {
							self.selectedImage = image

						}
					}
				case .failure(let error):
					print("Photo picker error: \(error)")
				}
			}
		}
	}
}

@available(iOS 17, *)
#Preview {
	@Previewable @ObservedObject var appCache = AppCache.shared
	FeedbackView(userId: UUID(), email: "user@example.com").environmentObject(appCache)
}
