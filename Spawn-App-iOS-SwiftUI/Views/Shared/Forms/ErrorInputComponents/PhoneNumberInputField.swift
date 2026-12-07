import SwiftUI

struct PhoneNumberInputField: View {
	@Binding var phoneNumber: String
	let hasError: Bool
	let errorMessage: String?
	@FocusState private var isPhoneFieldFocused: Bool

	@Environment(\.colorScheme) private var colorScheme

	// These fields sit on a fixed light fill, which made the default (white) text and placeholder
	// invisible in dark mode. Match the other auth input styles: #2C2C2C fill with white text.
	private var inputBackgroundColor: Color {
		colorScheme == .dark ? Color(hex: "#2C2C2C") : Color(hex: colorsGrayInput)
	}

	private var inputTextColor: Color {
		colorScheme == .dark ? Color(hex: colorsWhite) : Color(red: 0.11, green: 0.11, blue: 0.11)
	}

	var body: some View {
		VStack(alignment: .leading, spacing: 8) {
			// Phone number input field
			HStack(spacing: 10) {
				Text("+1")
					.font(Font.custom("Onest", size: 16).weight(.medium))
					.foregroundColor(inputTextColor)

				TextField("778-100-1000", text: $phoneNumber)
					.font(Font.custom("Onest", size: 16).weight(.medium))
					.foregroundColor(inputTextColor)
					.keyboardType(.numberPad)
					.focused($isPhoneFieldFocused)
					.toolbar {
						ToolbarItemGroup(placement: .keyboard) {
							Spacer()
							Button("Done") {
								isPhoneFieldFocused = false
								// Force dismiss keyboard for number pad
								UIApplication.shared.sendAction(
									#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
							}
							.font(.onestMedium(size: 16))
							.foregroundColor(.blue)
						}
					}
					.onSubmit {
						isPhoneFieldFocused = false
					}
			}
			.padding(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
			.frame(height: 63)
			.background(inputBackgroundColor)
			.cornerRadius(16)
			.overlay(
				RoundedRectangle(cornerRadius: 16)
					.inset(by: 1)
					.stroke(hasError ? Color(red: 0.99, green: 0.31, blue: 0.30) : Color.clear, lineWidth: 1)
			)

			// Error message
			if hasError, let errorMessage = errorMessage {
				ErrorMessageView(message: errorMessage)
			}
		}
	}
}
