/// Keeps edits in the order they were made while dictated text is still being transcribed: a key
/// typed meanwhile waits for what was said before it. Used from the main thread.
public final class EditQueue {
    private final class Slot { var edit: (() -> Void)? }
    private var slots: [Slot] = []
    private var running = false

    public init() {}

    /// Nothing is waiting.
    public var isEmpty: Bool { slots.isEmpty }

    /// Runs `edit` now, or after the places reserved before it are filled.
    public func run(_ edit: @escaping () -> Void) {
        // An edit made by the edit that is running belongs to it.
        if running { edit(); return }
        let slot = Slot()
        slot.edit = edit
        slots.append(slot)
        drain()
    }

    /// Holds a place for text that arrives later; call the result with the edit that inserts it.
    public func reserve() -> (@escaping () -> Void) -> Void {
        let slot = Slot()
        slots.append(slot)
        return { [weak self] edit in
            slot.edit = edit
            self?.drain()
        }
    }

    /// Drops everything waiting (the keyboard goes away).
    public func clear() { slots = [] }

    private func drain() {
        guard !running else { return }
        running = true
        defer { running = false }
        while let edit = slots.first?.edit {
            slots.removeFirst()
            edit()
        }
    }
}
