import SwiftData
import SwiftUI

/// With no goals the app is one question; after that it is Home.
struct RootView: View {
    @Query(sort: \Goal.place) private var goals: [Goal]

    var body: some View {
        if goals.isEmpty {
            NewGoalView(isFirst: true).transition(.opacity)
        } else {
            HomeView(goals: goals).transition(.opacity)
        }
    }
}
