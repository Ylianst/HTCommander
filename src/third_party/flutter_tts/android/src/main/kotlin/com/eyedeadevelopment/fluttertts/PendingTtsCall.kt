package com.eyedeadevelopment.fluttertts

// Replayed calls run from an initialization callback, outside MethodChannel's error boundary.
internal fun pendingTtsCall(onFailure: (RuntimeException) -> Unit, call: () -> Unit): Runnable =
    Runnable {
        try {
            call()
        } catch (error: RuntimeException) {
            onFailure(error)
        }
    }
