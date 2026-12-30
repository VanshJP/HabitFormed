import FoundationModels

/// One stretch of a trail as the model writes it.
@Generable
nonisolated struct ModelStep {
    @FoundationModels.Guide(description: "What you do in one sitting, imperative, at most 24 characters")
    var title: String
    @FoundationModels.Guide(description: "0 for anything done only once, like choosing, buying or booking. Otherwise 2 to 4 times a week", .range(0...7))
    var timesPerWeek: Int
}
