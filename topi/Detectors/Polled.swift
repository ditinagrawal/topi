/// A detector the overlay asks to re-read its state on every tick. Each one
/// throttles itself, so a tick costs almost nothing when nothing is due.
protocol Polled: AnyObject {
    func poll()
}
