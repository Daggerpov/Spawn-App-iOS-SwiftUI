import SwiftUI

/// Everything about one piece of feedback: the full message, screenshot, resolution note and dates.
struct FeedbackDetailView: View {
	let item: MyFeedbackDTO
	@Environment(\.dismiss) private var dismiss

	var body: some View {
		VStack(spacing: 0) {
			header

			ScrollView {
				VStack(alignment: .leading, spacing: 20) {
					HStack(spacing: 8) {
						Image(systemName: item.type.iconName)
							.font(.system(size: 16))
							.foregroundColor(universalAccentColor)
						Text(item.type.listLabel)
							.font(.onestSemiBold(size: 18))
							.foregroundColor(universalAccentColor)
						Spacer()
						FeedbackStatusChip(status: item.status)
					}

					Text(item.message)
						.font(.onestRegular(size: 16))
						.foregroundColor(universalAccentColor)
						.frame(maxWidth: .infinity, alignment: .leading)
						.textSelection(.enabled)

					if let url = item.imageURL {
						AsyncImage(url: url) { phase in
							switch phase {
							case .success(let image):
								image.resizable().scaledToFit()
							case .failure:
								Label("Couldn't load the screenshot", systemImage: "photo")
									.font(.onestMedium(size: 14))
									.foregroundColor(figmaBlack300)
							default:
								ProgressView().frame(maxWidth: .infinity, minHeight: 120)
							}
						}
						.frame(maxWidth: .infinity)
						.clipShape(RoundedRectangle(cornerRadius: 10))
						.accessibilityLabel("Screenshot you attached")
					}

					if let note = item.displayNote {
						VStack(alignment: .leading, spacing: 8) {
							Text("What changed")
								.font(.onestSemiBold(size: 14))
								.foregroundColor(figmaBlack300)
							FeedbackResolutionNote(note: note)
						}
					}

					VStack(alignment: .leading, spacing: 6) {
						Text("Submitted \(item.submittedAt.formatted(date: .long, time: .shortened))")
						if item.status == .resolved, let resolvedAt = item.resolvedAt {
							Text("Resolved \(resolvedAt.formatted(date: .long, time: .shortened))")
						}
					}
					.font(.onestMedium(size: 13))
					.foregroundColor(figmaBlack300)
				}
				.padding(.horizontal)
				.padding(.top, 10)
				.padding(.bottom, 100)
			}
		}
		.background(universalBackgroundColor)
		.navigationBarHidden(true)
	}

	private var header: some View {
		HStack {
			UnifiedBackButton { dismiss() }
			Spacer()
			Text(item.type.listLabel)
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
}

#if DEBUG
	@available(iOS 17, *)
	#Preview {
		FeedbackDetailView(item: MyFeedbackDTO.samples[0])
	}
#endif
