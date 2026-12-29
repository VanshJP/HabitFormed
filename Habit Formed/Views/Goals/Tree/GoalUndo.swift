import SwiftData
import SwiftUI

/// The last thing done on the Goals page, and how to take it back.
enum GoalUndo {
    case check(YearGoal)
    case move(GoalMover.Snapshot, message: String)

    var message: String {
        switch self {
        case .check(let goal): "\(goal.title) done"
        case .move(_, let message): message
        }
    }

    func take(back goals: [YearGoal], in context: ModelContext) {
        switch self {
        case .check(let goal): goal.setDone(false, in: context)
        case .move(let snapshot, _): GoalMover.restore(snapshot, goals: goals, in: context)
        }
    }
}

/// The capsule that takes something off its goal: let go over it.
struct GoalExit: View {
    let title: String
    let isOver: Bool

    var body: some View {
        Text(title)
            .font(.body.weight(.semibold))
            .foregroundStyle(isOver ? AppColors.inkOnLight : .white)
            .padding(.horizontal, 24)
            .frame(minHeight: 52)
            .background(Capsule().fill(isOver ? AppColors.solidWhite : AppColors.liftedPlate))
            .overlay { Capsule().strokeBorder(.white.opacity(isOver ? 0 : 0.35), style: StrokeStyle(lineWidth: 1.5, dash: [5, 5])) }
            .shadow(color: .black.opacity(0.3), radius: 12, y: 6)
            .scaleEffect(isOver ? 1.05 : 1)
            .motion(AppMotion.snap, value: isOver)
    }
}
