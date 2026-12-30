import Foundation

nonisolated extension Guide {
    /// Every trail, the narrowest first: the first that suits wins.
    static let library: [Trail] = levelTrails + totalTrails + quitTrails + moneyTrails + audienceTrails + raceTrails + outdoorTrails
        + strengthTrails + bodyTrails + mindTrails + readingTrails + learningTrails + workTrails + lifeTrails + goingTrails + countTrails
}
