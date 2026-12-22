package demo.pudge.showcase

// One fictional evening. All times are minutes from the same invented midnight.
data class Care(
    val meals: Set<String> = setOf("Breakfast"),
    val estimate: Int = 23 * 60,
    val edit: Int? = null
) {
    val bedtime = 22 * 60 + 30
    val shown get() = edit ?: estimate
    fun toggle(meal: String) = copy(meals = if (meal in meals) meals - meal else meals + meal)
    fun adjust(delta: Int) = copy(edit = (shown + delta).coerceIn(bedtime, 23 * 60 + 45))
    fun laterSignal() = copy(estimate = 23 * 60 + 20)
    fun useEstimate() = copy(edit = null)
}

fun clock(minutes: Int) = (minutes / 60).toString() + ":" + (minutes % 60).toString().padStart(2, '0')
