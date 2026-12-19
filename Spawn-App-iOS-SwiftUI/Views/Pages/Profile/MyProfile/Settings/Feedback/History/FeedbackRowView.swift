import SwiftUI

/// One entry in the Your feedback list.
struct FeedbackRowView: View {
	let item: MyFeedbackDTO

	var body: some View {
		VStack(alignment: .leading, spacing: 10) {
			HStack(spacing: 8) {
				Image(systemName: item.type.iconName)
					.font(.system(size: 14))
					.foregroundColor(universalAccentColor)
				Text(item.type.listLabel)
					.font(.onestSemiBold(size: 15))
					.foregroundColor(universalAccentColor)
				Spacer()
				FeedbackStatusChip(status: item.status)
			}

			HStack(alignment: .top, spacing: 12) {
				Text(item.message)
					.font(.onestRegular(size: 15))
					.foregroundColor(universalAccentColor)
					.lineLimit(3)
					.multilineTextAlignment(.leading)
					.frame(maxWidth: .infinity, alignment: .leading)

				if let url = item.imageURL {
					FeedbackThumbnail(url: url)
				}
			}

			if let note = item.displayNote {
				FeedbackResolutionNote(note: note, lineLimit: 3)
			}

			Text(item.submittedAt.formatted(date: .abbreviated, time: .omitted))
				.font(.onestMedium(size: 12))
				.foregroundColor(figmaBlack300)
		}
		.padding(14)
		.frame(maxWidth: .infinity, alignment: .leading)
		.background(Color.secondary.opacity(0.1))
		.cornerRadius(10)
		.contentShape(Rectangle())
	}
}

/// Square screenshot preview used in the list.
struct FeedbackThumbnail: View {
	let url: URL
	var size: CGFloat = 56

	var body: some View {
		AsyncImage(url: url) { phase in
			switch phase {
			case .success(let image):
				image.resizable().scaledToFill()
			case .failure:
				Image(systemName: "photo")
					.foregroundColor(figmaBlack300)
			default:
				ProgressView()
			}
		}
		.frame(width: size, height: size)
		.background(Color.secondary.opacity(0.15))
		.clipShape(RoundedRectangle(cornerRadius: 8))
		.accessibilityLabel("Screenshot")
	}
}
