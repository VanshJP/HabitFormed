import FoundationModels

@Generable
nonisolated struct ModelTrail {
    @FoundationModels.Guide(description: "Three to five steps in order, the first done once today", .maximumCount(6))
    var steps: [ModelStep]
}
