package com.eyedeadevelopment.fluttertts

fun main() {
    val errors = mutableListOf<RuntimeException>()
    var completed = 0
    val calls = listOf(
        pendingTtsCall({ errors.add(it) }) { "invalid-rate".toFloat() },
        pendingTtsCall({ errors.add(it) }) { val text: String? = null; text!!.length },
        pendingTtsCall({ errors.add(it) }) { completed++ }
    )
    calls.forEach { it.run() }
    check(errors.size == 2)
    check(errors[0] is NumberFormatException)
    check(errors[1] is NullPointerException)
    check(completed == 1)
    println("Deferred TTS malformed-call error delivery and continued replay passed")
}
