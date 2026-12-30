import SwiftUI

/// One step of a plan: a mark for where it stands, what it is, and how much of
/// it there is. On a goal's page and on a plan not yet begun.
struct PlanRow<Trailing: View>: View {
    enum Mark { case behind, here, ahead, new }

    var mark: Mark
    var title: String
    var detail = ""
    @ViewBuilder var trailing: Trailing

    @Environment(\.palette) private var palette
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 13

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            symbol.frame(width: size * 1.3)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.face(mark == .here ? .step : .body))
                    .foregroundStyle(mark == .behind || mark == .new ? palette.quiet : palette.ink)
                if !detail.isEmpty { Text(detail).font(.face(.small)).foregroundStyle(palette.quiet) }
                trailing
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 10)
        .frame(minHeight: Metrics.touch)
        .contentShape(.rect)
    }

    private var symbol: some View {
        Group {
            switch mark {
            case .behind: Image(systemName: "checkmark").foregroundStyle(palette.quiet)
            case .here: Image(systemName: "circle.fill").foregroundStyle(palette.flag)
            case .ahead: Image(systemName: "circle").foregroundStyle(palette.quiet)
            case .new: Image(systemName: "plus").foregroundStyle(palette.quiet)
            }
        }
        .font(.system(size: mark == .ahead ? size * 0.72 : size, weight: .bold))
        .accessibilityHidden(true)
    }
}

extension PlanRow where Trailing == EmptyView {
    init(mark: Mark, title: String, detail: String = "") {
        self.init(mark: mark, title: title, detail: detail) { EmptyView() }
    }
}
