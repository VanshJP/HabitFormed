import SwiftUI

/// "Goals", and the year they are for: a menu once there is more than one.
struct GoalsTitle: View {
    @Binding var year: Int
    let years: [Int]

    var body: some View {
        HStack(spacing: 8) {
            Text("Goals")
                .font(.title.bold())
                .foregroundStyle(.white)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
            if years.count > 1 {
                Menu {
                    Picker("Year", selection: $year) {
                        ForEach(years, id: \.self) { Text(String($0)).tag($0) }
                    }
                } label: {
                    PageTopTitle(text: String(year), isQuiet: true)
                }
                .buttonStyle(GlassPressStyle())
                .onChange(of: year) { Haptics.selection() }
            } else {
                PageTopTitle(text: String(year), isQuiet: true, hasMenu: false)
            }
        }
    }
}
