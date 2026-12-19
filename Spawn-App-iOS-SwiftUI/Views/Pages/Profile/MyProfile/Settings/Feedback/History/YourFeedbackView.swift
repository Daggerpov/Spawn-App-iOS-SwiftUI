import SwiftUI

/// "Your feedback": everything the signed-in user has sent from the Send Feedback screen, with its status.
/// Pushed from Settings and Send Feedback; presented full screen when a "feedback resolved" push is tapped.
struct YourFeedbackView: View {
	@State private var viewModel: YourFeedbackViewModel
	@Environment(\.dismiss) private var dismiss

	init(viewModel: YourFeedbackViewModel = YourFeedbackViewModel()) {
		_viewModel = State(wrappedValue: viewModel)
	}

	var body: some View {
		VStack(spacing: 0) {
			header

			switch viewModel.phase {
			case .loading:
				LoadingStateView(message: "Loading your feedback...")
			case .failed(let message):
				errorState(message)
			case .loaded:
				if viewModel.items.isEmpty {
					EmptyStateView(
						systemImageName: "text.bubble",
						title: "No feedback yet",
						subtitle: "Anything you send us from Send Feedback will show up here, with its status.",
						imageSize: 90
					)
				} else {
					list
				}
			}
		}
		.background(universalBackgroundColor)
		.navigationBarHidden(true)
		.task { await viewModel.load() }
	}

	private var header: some View {
		HStack {
			UnifiedBackButton { dismiss() }
			Spacer()
			Text("Your feedback")
				.font(.onestSemiBold(size: 20))
				.foregroundColor(universalAccentColor)
			Spacer()
			Image(systemName: "chevron.left")
				.font(.system(size: 20, weight: .semibold))
				.foregroundColor(.clear)
		}
		.padding(.horizontal, 25)
		.padding(.vertical, 12)
	}

	private var list: some View {
		ScrollView {
			LazyVStack(spacing: 12) {
				ForEach(viewModel.items) { item in
					NavigationLink(destination: FeedbackDetailView(item: item)) {
						FeedbackRowView(item: item)
					}
					.buttonStyle(.plain)
				}
			}
			.padding(.horizontal)
			.padding(.top, 8)
			// Clear the floating tab bar when this is pushed inside the profile tab
			.padding(.bottom, 100)
		}
		.refreshable { await viewModel.refresh() }
	}

	private func errorState(_ message: String) -> some View {
		ScrollView {
			VStack(spacing: 16) {
				Image(systemName: "wifi.exclamationmark")
					.font(.system(size: 44))
					.foregroundColor(figmaBlack300)
				Text("Couldn't load your feedback")
					.font(.onestSemiBold(size: 18))
					.foregroundColor(universalAccentColor)
				Text(message)
					.font(.onestRegular(size: 15))
					.foregroundColor(figmaBlack300)
					.multilineTextAlignment(.center)
					.padding(.horizontal, 32)
				Button {
					Task {
						await viewModel.load()
					}
				} label: {
					Text("Try again")
						.font(.onestSemiBold(size: 16))
						.foregroundColor(.white)
						.padding(.horizontal, 28)
						.padding(.vertical, 12)
						.background(Capsule().fill(Color(red: 0.33, green: 0.42, blue: 0.93)))
				}
			}
			.frame(maxWidth: .infinity)
			.padding(.top, 80)
		}
		.refreshable { await viewModel.refresh() }
	}
}

#if DEBUG
	@available(iOS 17, *)
	#Preview("List") {
		NavigationStack {
			YourFeedbackView(viewModel: YourFeedbackViewModel(service: MockFeedbackHistoryService()))
		}
	}

	@available(iOS 17, *)
	#Preview("Empty") {
		NavigationStack {
			YourFeedbackView(viewModel: YourFeedbackViewModel(service: MockFeedbackHistoryService(items: [])))
		}
	}
#endif
