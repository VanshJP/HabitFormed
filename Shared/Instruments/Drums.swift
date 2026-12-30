import Foundation

/// A number as drums, each turned to a digit.
nonisolated struct Drums: Equatable, Sendable {
    struct Drum: Equatable, Sendable {
        /// Whole turns are kept, so 10 to 9 is one step back and not nine on.
        var turn: Double
        /// Ten digits, or six for the tens of minutes.
        var faces = 10
        /// ".", ":" or "," printed before the digit.
        var mark = ""
        /// The stretch of it that was there this morning. The rest of it is
        /// yours, and orange.
        var plain: ClosedRange<Double>?

        /// Whether what it shows was turned to today.
        var isYours: Bool { plain.map { !$0.contains(turn) } ?? false }

        func turned(by: Double) -> Drum {
            var drum = self
            drum.turn += by
            drum.plain = plain.map { $0.lowerBound + by...$0.upperBound + by }
            return drum
        }
    }

    var drums: [Drum]
    /// The one that one notch turns.
    var accent: Int

    var count: Int { drums.count }
    var turns: [Double] {
        get { drums.map(\.turn) }
        set { for i in drums.indices { drums[i].turn = newValue[safe: i] ?? drums[i].turn } }
    }

    static let most = 6
    /// From side to side, in the units the art was baked in (`Tools/Art`).
    var span: Double { min(1.2 * Double(count), 3.5) }
    /// From the middle of one to the next.
    var pitch: Double { span / Double(count) }
    /// The middle of one, across.
    func centre(_ i: Int) -> Double { pitch * (Double(i) - Double(count - 1) / 2) }

    /// A nought before the number is not printed: it says nothing.
    func isBlank(_ face: Int, on i: Int) -> Bool {
        let last = (drums.firstIndex { [".", ":"].contains($0.mark) } ?? count) - 1
        return face == 0 && i < last && drums[..<i].allSatisfy { $0.turn < 0.5 }
    }

    /// The same number with blank drums before it.
    func padded(to count: Int) -> Drums {
        var wide = self
        for _ in 0..<max(count - self.count, 0) {
            wide.drums.insert(Drum(turn: 0), at: 0)
            wide.accent += 1
        }
        return wide
    }

    /// Part way from one number to the next: 0 is still this one, 1 is there.
    func toward(_ next: Drums, _ share: Double) -> Drums {
        let from = padded(to: next.count), to = next.padded(to: from.count).nearest(to: from)
        var part = to
        for i in part.drums.indices {
            part.drums[i].turn = from.drums[i].turn + (to.drums[i].turn - from.drums[i].turn) * share
            part.drums[i].plain = to.drums[i].plain ?? from.drums[i].plain
        }
        return part
    }

    /// Every drum the short way round from where it stands to the same digits.
    /// One that is orange leaves the way that keeps it so until it has gone.
    func nearest(to other: Drums) -> Drums {
        guard count == other.count else { return self }
        var near = self
        for (i, from) in other.drums.enumerated() {
            let faces = Double(drums[i].faces), way = drums[i].turn - from.turn
            let short = drums[i].turned(by: way.remainder(dividingBy: faces) - way)
            near.drums[i] = [0, faces, -faces].map(short.turned).first { drum in
                (drum.plain?.contains(from.turn) ?? true) == !from.isYours
            } ?? short
        }
        return near
    }
}

nonisolated extension Drums {
    /// Turned to a dial's number. `least` keeps a drum that a finger is on.
    /// `by` is how far that finger has turned `touched`, or the one a notch
    /// turns.
    init(_ dial: Dial, least: Int = 1, touched: Int? = nil, by faces: Double = 0) {
        self.init(dial.value, unit: dial.unit, step: dial.notch, isTime: dial.isTime, least: least, touched: touched, by: faces)
        guard let morning = dial.morning else { return }
        let was = Drums(morning, unit: dial.unit, step: dial.notch, isTime: dial.isTime, least: count)
        // What is left only goes down, and one drum at a time.
        if dial.way == .left { drums[accent].plain = was.drums[was.accent].turn - 0.5...Double.infinity } else { self = since(was) }
    }

    /// Orange on every digit that is no longer what it was, either way.
    func since(_ was: Drums) -> Drums {
        var new = self
        for (i, was) in zip(drums.indices, was.padded(to: count).drums.suffix(count)) {
            let way = (drums[i].turn - was.turn).remainder(dividingBy: Double(was.faces)), stood = drums[i].turn - way
            if abs(way) > 0.001 { new.drums[i].plain = stood - 0.5...stood + 0.5 }
        }
        return new
    }

    /// `unit` is the smallest thing shown: a second, a minute, a tenth. A drum
    /// part way to its next digit carries the one before it over with it, as an
    /// odometer does. Those after it stay as they are.
    init(_ value: Double, unit: Double = 1, step: Double = 1, isTime: Bool = false, least: Int = 1, touched: Int? = nil, by faces: Double = 0) {
        let all = (max(0, value / unit) + 0.000_1).rounded(.down), step = max(1, (step / unit).rounded())

        var places: [(size: Double, faces: Int, mark: String)] = []
        var size = 1.0, least = least
        func add(_ faces: Int, _ mark: String = "") {
            places.append((size, faces, mark))
            size *= Double(faces)
        }
        add(10, unit < 1 ? "." : "")
        if isTime { add(6, ":") }
        if unit < 1 { least = max(least, 2) }
        while size <= all || places.count < least, places.count < Self.most { add(10) }
        if !isTime, unit >= 1, places.count > 3 { places[2].mark = "," }

        let last = places.count - 1
        let moving = touched.map { last - $0 } ?? min(places.firstIndex { $0.size * Double($0.faces) > step } ?? 0, last)
        let turned = max(0, (all / places[moving].size).rounded(.down) + faces), whole = turned.rounded(.down)
        drums = places.enumerated().map { i, place in
            var turn = (all / place.size).rounded(.down)
            if i == moving { turn = turned }
            if i > moving {
                let over = place.size / places[moving].size
                turn = (whole / over).rounded(.down)
                // It goes over only when all below it are on their last.
                if whole - turn * over + 1 >= over { turn += turned - whole }
            }
            return Drum(turn: turn, faces: place.faces, mark: place.mark)
        }.reversed()
        accent = last - moving
    }

    /// What one face of a drum is worth, for turning a number digit by digit.
    func worth(of index: Int, on dial: Dial) -> Double { drums[(index + 1)...].reduce(dial.unit) { $0 * Double($1.faces) } }

    /// Whether another set of drums is the same machine turned otherwise.
    func isLike(_ other: Drums) -> Bool {
        drums.map(\.faces) == other.drums.map(\.faces) && drums.map(\.mark) == other.drums.map(\.mark)
    }
}

nonisolated extension Dial {
    /// The smallest thing its drums show.
    var unit: Double {
        if isTime { return notch >= 60 ? 60 : 1 }
        return notch != notch.rounded() ? 0.1 : value >= 1_000_000 ? 1_000 : 1
    }
}
