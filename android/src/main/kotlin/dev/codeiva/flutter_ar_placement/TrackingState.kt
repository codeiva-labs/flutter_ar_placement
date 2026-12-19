package dev.codeiva.flutter_ar_placement

import com.google.ar.core.TrackingState

/**
 * Wire names for the ARCore camera tracking state reported to Dart.
 *
 * Kept as a pure mapping so the wire contract is unit-testable without an ARCore session.
 */
internal fun trackingStateWire(state: TrackingState): String = when (state) {
    TrackingState.TRACKING -> "tracking"
    TrackingState.PAUSED -> "paused"
    TrackingState.STOPPED -> "stopped"
    else -> "unknown"
}

/**
 * Remembers the last tracking state sent to Dart so the plugin only emits on change.
 */
internal class TrackingStateGate {
    var lastState: String? = null
    var lastReason: String? = null

    /** Returns true when the given state/reason differs from the last reported pair. */
    fun shouldReport(state: String, reason: String?): Boolean {
        if (state == lastState && reason == lastReason) return false
        lastState = state
        lastReason = reason
        return true
    }
}
