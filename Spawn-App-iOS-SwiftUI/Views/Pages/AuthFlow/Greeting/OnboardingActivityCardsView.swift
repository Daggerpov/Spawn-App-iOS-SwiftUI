import SwiftUI

/// Decorative example cards for the first onboarding page. Each time the page appears it
/// draws four events from a pool based on the original Figma sample activities, hosted by
/// and attended by the three team members whose photos the app may show. No network requests.
struct OnboardingActivityCardsView: View {
	@State private var cards = OnboardingSampleCard.randomSet()

	var body: some View {
		GeometryReader { geometry in
			ZStack(alignment: .topLeading) {
				card(cards[0], happeningNow: true)
					.rotationEffect(.degrees(-5))
					.offset(x: 5, y: 25)

				card(cards[1])
					.scaleEffect(0.75, anchor: .topLeading)
					.rotationEffect(.degrees(-10), anchor: .topLeading)
					.offset(x: 305, y: 75)

				card(cards[2], width: 240)
					.scaleEffect(0.8, anchor: .topLeading)
					.rotationEffect(.degrees(-10), anchor: .topLeading)
					.offset(x: 0, y: 195)

				card(cards[3], width: 244)
					.rotationEffect(.degrees(5), anchor: .topLeading)
					.offset(x: 218, y: 155)
			}
			.frame(width: 500, height: 288, alignment: .topLeading)
			.scaleEffect(geometry.size.width / 500, anchor: .topLeading)
		}
		.aspectRatio(500.0 / 288, contentMode: .fit)
		.clipped()
		.accessibilityElement(children: .ignore)
		.accessibilityLabel("Example activities from friends")
	}

	private func card(_ card: OnboardingSampleCard, happeningNow: Bool = false, width: CGFloat = 270)
		-> some View
	{
		VStack(alignment: .leading, spacing: 9) {
			HStack(alignment: .top, spacing: 8) {
				VStack(alignment: .leading, spacing: 4) {
					Text(card.event.title)
						.font(.onestSemiBold(size: 14))
						.lineLimit(1)
					Text("By \(card.host.name) · \(card.time)")
						.font(.onestRegular(size: 9))
						.lineLimit(1)
				}
				Spacer(minLength: 0)
				HStack(spacing: -5) {
					ForEach(card.attendees, id: \.self) { person in
						Image(person.imageName)
							.resizable()
							.scaledToFill()
							.frame(width: 21, height: 21)
							.clipShape(Circle())
							.overlay(Circle().stroke(.white.opacity(0.65), lineWidth: 1))
					}
					Text("+\(card.extraCount)")
						.font(.onestMedium(size: 8))
						.foregroundStyle(Color(hex: card.event.color))
						.frame(width: 22, height: 22)
						.background(.white, in: Circle())
				}
			}

			HStack(spacing: 6) {
				Label("\(card.event.place) · \(card.distance)", systemImage: card.event.symbol)
					.font(.onestMedium(size: 9))
					.lineLimit(1)
					.padding(.horizontal, 7)
					.padding(.vertical, 4)
					.background(.black.opacity(0.13), in: Capsule())
				Spacer(minLength: 0)
				Text(happeningNow ? "Happening Now" : "Later Today")
					.font(.onestMedium(size: 8))
					.foregroundStyle(happeningNow ? Color.black : Color(.label))
					.padding(.horizontal, 6)
					.padding(.vertical, 4)
					.background(happeningNow ? figmaGreen : Color(.systemGray5), in: Capsule())
			}
		}
		.foregroundStyle(.white)
		.padding(11)
		.frame(width: width, height: 94)
		.background(ActivityCardGradientBackground(color: Color(hex: card.event.color), cornerRadius: 10))
		.shadow(color: .black.opacity(0.12), radius: 3, y: 3)
	}
}

/// The only people whose photos and names appear in onboarding illustrations.
enum OnboardingSamplePerson: CaseIterable {
	case danielAgapov, danielLee, ethanHansen

	var name: String {
		switch self {
		case .danielAgapov: return "Daniel Agapov"
		case .danielLee: return "Daniel Lee"
		case .ethanHansen: return "Ethan Hansen"
		}
	}

	var imageName: String {
		switch self {
		case .danielAgapov: return "Onboarding_Daniel_Agapov"
		case .danielLee: return "Onboarding_Daniel_Lee"
		case .ethanHansen: return "Onboarding_Ethan_Hansen"
		}
	}
}

struct OnboardingSampleEvent {
	let title: String
	let place: String
	let symbol: String
	let color: String

	/// Morning Jog, Lunch @ Bigway?, Hoop Runs and Climb Sesh come from the Figma onboarding
	/// cards; Dinner @ Chipotle, Billiards Tourney and Poker Night from the Figma app previews.
	static let pool: [OnboardingSampleEvent] = [
		.init(title: "Morning Jog", place: "Main Mall", symbol: "figure.run", color: colorsRed600),
		.init(title: "Lunch @ Bigway?", place: "Allison Rd", symbol: "fork.knife", color: colorsTeal600),
		.init(title: "Hoop Runs", place: "UBC Rec", symbol: "basketball", color: colorsPurple600),
		.init(title: "Climb Sesh", place: "Progression", symbol: "figure.climbing", color: colorsBlue600),
		.init(title: "Dinner @ Chipotle", place: "Wesbrook", symbol: "fork.knife", color: colorsPink600),
		.init(title: "Billiards Tourney", place: "The Pit Pub", symbol: "trophy", color: colorsGreen600),
		.init(title: "Poker Night", place: "Totem Park", symbol: "suit.spade.fill", color: colorsIndigo600),
		.init(title: "Late Night Hoops", place: "Rec Centre", symbol: "basketball", color: colorsRed600),
		.init(title: "Study Sesh", place: "IKB Library", symbol: "book.fill", color: colorsIndigo600),
		.init(title: "Sunset Hike", place: "Spirit Park", symbol: "figure.hiking", color: colorsGreen600),
		.init(title: "Beach Volleyball", place: "Jericho", symbol: "volleyball", color: colorsRed600),
		.init(title: "Bubble Tea Run", place: "Village", symbol: "cup.and.saucer.fill", color: colorsPink600),
	]
}

struct OnboardingSampleCard {
	let event: OnboardingSampleEvent
	let host: OnboardingSamplePerson
	let attendees: [OnboardingSamplePerson]
	let time: String
	let distance: String
	let extraCount: Int

	private static let times = ["7–8:30 AM", "9–10 AM", "12–1 PM", "1–2:30 PM", "4–5:30 PM", "6–7 PM", "8–9:30 PM"]
	private static let distances = ["100m away", "250m away", "450m away", "500m away", "800m away"]

	/// Four different events, one per color family, so no two cards look alike.
	static func randomSet() -> [OnboardingSampleCard] {
		// Once the card gradient is applied these read as four colors: blue (blue, purple,
		// indigo), green (teal, green), red and pink. Pick one card from each.
		func family(_ color: String) -> String {
			switch color {
			case colorsPurple600, colorsIndigo600: return colorsBlue600
			case colorsTeal600: return colorsGreen600
			default: return color
			}
		}
		var usedColors = Set<String>()
		var events: [OnboardingSampleEvent] = []
		for event in OnboardingSampleEvent.pool.shuffled() where !usedColors.contains(family(event.color)) {
			usedColors.insert(family(event.color))
			events.append(event)
			if events.count == 4 { break }
		}
		return events.map { event in
			let host = OnboardingSamplePerson.allCases.randomElement() ?? .danielAgapov
			let others = OnboardingSamplePerson.allCases.filter { $0 != host }.shuffled()
			return OnboardingSampleCard(
				event: event,
				host: host,
				attendees: Array(others.prefix(2)),
				time: times.randomElement() ?? times[0],
				distance: distances.randomElement() ?? distances[0],
				extraCount: Int.random(in: 3...14)
			)
		}
	}
}
