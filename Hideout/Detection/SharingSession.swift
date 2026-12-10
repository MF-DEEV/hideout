import Foundation

/// Turns a stream of observations into one answer: is the screen being shared?
///
/// The session is a set of sources (signature ids, plus manual mode). It starts when a source
/// has been seen for `startDelay`, and ends when no source has been seen for `endDelay`, so
/// switching windows doesn't make Hideout flicker. While a share runs, a "holding" match (a hidden
/// Chrome bar) or unreadable window titles keep it alive instead of ending it.
struct SharingSession: Equatable, Sendable {
    enum Transition: Equatable, Sendable {
        case started
        case ended
    }

    var startDelay: TimeInterval = 1
    var endDelay: TimeInterval = 5

    private(set) var isSharing = false
    /// The detected sources that keep the session going. Empty in manual mode without detection.
    private(set) var sources: Set<String> = []
    /// True when the session only goes on because of a hold (hidden bar, unreadable titles).
    private(set) var isHolding = false
    private(set) var isManual = false

    /// Window titles were readable at some point in this session. Only then does losing them
    /// mean "hold": a session found without Screen Recording (a recording process, a shared
    /// tab) ends the normal way.
    private var sawTitles = false
    private var firstSeen: Date?
    private var lastSeen: Date?
    /// Sources the user ended by hand. They are ignored until they disappear.
    private var dismissed: Set<String> = []

    mutating func update(_ observation: ShareObservation, at now: Date) -> Transition? {
        if observation.titlesVisible {
            // Unreadable titles hide window sources, which says nothing about whether they're gone.
            dismissed.formIntersection(observation.sharing.union(observation.holding))
        }
        let live = observation.sharing.subtracting(dismissed)

        guard isSharing else {
            if live.isEmpty {
                firstSeen = nil
                return nil
            }
            let since = firstSeen ?? now
            firstSeen = since
            guard now.timeIntervalSince(since) >= startDelay else { return nil }
            sawTitles = observation.titlesVisible
            return start(sources: live, at: now)
        }

        if observation.titlesVisible {
            sawTitles = true
        } else if sawTitles {
            // Screen Recording stopped working mid-share: every title reads empty, which says
            // nothing about the share. Keep going until the user ends it.
            isHolding = true
            lastSeen = now
            return nil
        }

        let held = observation.holding.subtracting(dismissed)
        let current = live.union(held)
        if !current.isEmpty || isManual {
            sources = current
            isHolding = live.isEmpty && !held.isEmpty && !isManual
            lastSeen = now
            return nil
        }
        guard let lastSeen, now.timeIntervalSince(lastSeen) >= endDelay else { return nil }
        return end()
    }

    /// Manual mode ("Start Hideout"). Starts at once, and turning it off ends the session at once
    /// unless a detected share is still going.
    mutating func setManual(_ on: Bool, at now: Date) -> Transition? {
        isManual = on
        if on {
            guard !isSharing else { return nil }
            sawTitles = false
            return start(sources: [], at: now)
        }
        guard isSharing, sources.isEmpty else { return nil }
        return end()
    }

    /// The user says the share is over. Sources seen right now are ignored until they go away,
    /// so a stuck window can't start the session again.
    mutating func endByUser() -> Transition? {
        guard isSharing else { return nil }
        dismissed.formUnion(sources)
        isManual = false
        return end()
    }

    /// Hideout was switched off: end without remembering anything.
    mutating func reset() -> Transition? {
        guard isSharing else {
            firstSeen = nil
            return nil
        }
        return end()
    }

    private mutating func start(sources: Set<String>, at now: Date) -> Transition {
        isSharing = true
        self.sources = sources
        isHolding = false
        firstSeen = nil
        lastSeen = now
        return .started
    }

    private mutating func end() -> Transition {
        isSharing = false
        sawTitles = false
        sources = []
        isHolding = false
        isManual = false
        firstSeen = nil
        lastSeen = nil
        return .ended
    }
}
