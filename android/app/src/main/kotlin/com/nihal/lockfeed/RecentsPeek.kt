package com.nihal.lockfeed

/**
 * Going to Recents and straight back to the same app: Android logs the launcher (which hosts Recents) coming to
 * the front, but nothing for the app coming back, because it never stopped. Without this, LockFeed would think
 * the home screen is still in front: no quiz, no Buddy, no minutes counted, while the user keeps scrolling.
 *
 * If the launcher came up while the app in front did not pause, and the launcher then goes away with no other
 * app opening, the user went back to that app. Pure logic, so it can be unit tested.
 */
class RecentsPeek {
    private var from: String? = null
    private var homeAt = 0L
    private val lastPause = HashMap<String, Long>()

    private fun pausedSince(pkg: String, t: Long) = (lastPause[pkg] ?: Long.MIN_VALUE) >= t - 2_000

    /**
     * One poll. [newest]/[newestAt]: the newest app that came to the front and when (null = none). [pauses]: the
     * newest pause/stop time per app in this poll. [homeLeft]: a launcher paused or stopped. Returns the app the
     * user went back to, or null.
     */
    fun update(
        newest: String?, newestAt: Long, front: String?, homes: Set<String>, pauses: Map<String, Long>, homeLeft: Boolean,
    ): String? {
        for ((p, t) in pauses) if (t > (lastPause[p] ?: Long.MIN_VALUE)) lastPause[p] = t
        if (lastPause.size > 64) lastPause.keys.retainAll(setOfNotNull(front, from))
        // A pause logged a little late still means it was a real Home press, not a Recents peek.
        from?.let { if (pausedSince(it, homeAt)) from = null }
        // The poll re-reads a short overlap: the same launcher showing up again is not news.
        if (newest != null && newest == front) return null
        if (newest != null) {
            from = if (newest in homes && front != null && front !in homes && !pausedSince(front, newestAt)) front else null
            homeAt = newestAt
            return null
        }
        if (homeLeft && front != null && front in homes) {
            val back = from
            from = null
            return back
        }
        return null
    }

    fun reset() {
        from = null
    }
}
