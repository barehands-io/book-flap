package io.barehands.bookflap.reader

internal enum class FlapPhase {
    Closed,
    Opening,
    Open,
    Closing;

    val moving get() = this == Opening || this == Closing
    val revealsAnswer get() = this == Opening || this == Open
    val settled get() = if (revealsAnswer) Open else Closed
}

internal data class FlapFrame(
    val closedOpacity: Float,
    val foldOpacity: Float,
    val rotationDegrees: Float,
    val answerOpacity: Float,
)

internal fun flapFrame(phase: FlapPhase, elapsedMs: Long, durationMs: Int, door: Boolean = false): FlapFrame {
    val fadeMs = 450f
    return when (phase) {
        FlapPhase.Closed -> FlapFrame(1f, 0f, 0f, 0f)
        FlapPhase.Open -> FlapFrame(0f, 0f, 0f, 1f)
        FlapPhase.Closing -> FlapFrame(
            closedOpacity = easeInOut((elapsedMs / fadeMs).coerceIn(0f, 1f)),
            foldOpacity = 0f,
            rotationDegrees = 0f,
            answerOpacity = 0f,
        )
        FlapPhase.Opening -> {
            val progress = (elapsedMs.toFloat() / durationMs).coerceIn(0f, 1f)
            val foldProgress = easeFlap(((progress - 0.12f) / 0.88f).coerceIn(0f, 1f))
            val foldOpacity = if (progress < 0.75f) {
                1f - 0.2f * easeFlap(((progress - 0.12f) / 0.63f).coerceIn(0f, 1f))
            } else {
                0.8f * (1f - easeFlap(((progress - 0.75f) / 0.25f).coerceIn(0f, 1f)))
            }
            FlapFrame(
                closedOpacity = 1f - easeInOut((elapsedMs / fadeMs).coerceIn(0f, 1f)),
                foldOpacity = foldOpacity,
                rotationDegrees = (if (door) -122f else -112f) * foldProgress,
                answerOpacity = easeInOut(((elapsedMs - 450L) / 300f).coerceIn(0f, 1f)),
            )
        }
    }
}

private fun easeInOut(value: Float): Float = value * value * (3f - 2f * value)

private fun easeFlap(value: Float): Float {
    if (value <= 0f) return 0f
    if (value >= 1f) return 1f
    val x1 = 0.4f
    val y1 = 0.05f
    val x2 = 0.25f
    val y2 = 1f
    var low = 0f
    var high = 1f
    repeat(14) {
        val t = (low + high) / 2f
        val x = cubic(t, x1, x2)
        if (x < value) low = t else high = t
    }
    return cubic((low + high) / 2f, y1, y2)
}

private fun cubic(t: Float, first: Float, second: Float): Float {
    val inverse = 1f - t
    return 3f * inverse * inverse * t * first +
        3f * inverse * t * t * second +
        t * t * t
}
