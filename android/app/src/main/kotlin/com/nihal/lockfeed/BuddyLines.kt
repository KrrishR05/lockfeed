package com.nihal.lockfeed

import kotlin.random.Random

/**
 * What Buddy says about time spent scrolling today (Instagram, YouTube and similar). Pure logic, no Android.
 *
 * Time, not a reel count: without Accessibility LockFeed only knows which app is open and for how long, and
 * an honest number lands better than a guessed one. Research and the persona panel (Nov 2026) said:
 *  - roasting is opt-in ([TONE_ROAST]); the default is kind,
 *  - kids and late nights (23:00 to 05:00) always get gentle lines,
 *  - roast the habit, never the person (no marks, body, family, intelligence),
 *  - roast lines go stale, so there are many, they rotate, and every third roast is a kind one,
 *  - turn time into the user's own unit (questions, mock tests) when they're preparing for an exam.
 */
object BuddyLines {
    const val TONE_KIND = 0
    const val TONE_ROAST = 1
    const val TONE_OFF = 2

    /** Minutes at which Buddy speaks up: 10, 20, 30, 45, 60, 90, 120, 150, 180, then every hour. */
    private val FIXED = listOf(10, 20, 30, 45, 60, 90, 120, 150, 180)

    private fun all(upTo: Int): List<Int> {
        val out = FIXED.toMutableList()
        var m = 240
        while (m <= upTo) { out.add(m); m += 60 }
        return out
    }

    /** Highest milestone <= [minutes] above [done], or null. */
    fun crossed(minutes: Int, done: Int): Int? = all(minutes).lastOrNull { it <= minutes && it > done }

    /** A notification only at the big steps, so it never nags. */
    fun notifies(m: Int): Boolean = m == 60 || m == 120 || m >= 180 && m % 60 == 0

    fun hm(mins: Int): String = when {
        mins < 60 -> "$mins min"
        mins % 60 == 0 -> "${mins / 60} h"
        else -> "${mins / 60} h ${mins % 60} min"
    }

    fun isNight(hour: Int) = hour >= 23 || hour < 5

    /** Exam-style units: about 30 s a question, and LockFeed's mock test is 15 minutes. */
    private fun questions(m: Int) = m * 2
    private fun mocks(m: Int) = maxOf(1, m / 15)

    private var last = ""
    private var roastsInRow = 0

    private fun pick(lines: List<String>, rnd: Random): String {
        val choices = lines.filter { it != last }.ifEmpty { lines }
        return choices[rnd.nextInt(choices.size)].also { last = it }
    }

    /**
     * The line for milestone [m] minutes. [exam] is the exam id the user prepares for (null = none),
     * [kid] is true in an app set up for a child.
     */
    fun line(m: Int, tone: Int, hour: Int, exam: String?, kid: Boolean, rnd: Random = Random.Default): String {
        val t = hm(m)
        if (kid) return pick(kidLines(t), rnd)
        if (isNight(hour)) return pick(nightLines(t), rnd)
        if (tone == TONE_ROAST) {
            // After two roasts in a row, one kind line: shame alone backfires.
            if (roastsInRow >= 2) {
                roastsInRow = 0
                return pick(kindLines(m, t, exam), rnd)
            }
            roastsInRow++
            return pick(roastLines(m, t, exam), rnd)
        }
        return pick(kindLines(m, t, exam), rnd)
    }

    private fun studyUnit(m: Int, exam: String?): String? = when {
        exam == null || exam == "other" -> null
        m >= 30 -> "${mocks(m)} mock test${if (mocks(m) == 1) "" else "s"}"
        else -> "${questions(m)} practice questions"
    }

    private fun examWord(exam: String?): String = when (exam) {
        "jee_main", "jee_adv" -> "JEE"
        "neet" -> "NEET"
        "upsc" -> "UPSC"
        "mpsc" -> "PSC"
        "ssc" -> "SSC"
        "cat" -> "CAT"
        "boards" -> "boards"
        else -> "exam"
    }

    fun kindLines(m: Int, t: String, exam: String?): List<String> {
        val unit = studyUnit(m, exam)
        val base = when {
            m <= 10 -> listOf(
                "10 minutes in. Still the plan?",
                "10 min. Remember why you opened this?",
                "Hi! 10 minutes so far. I'm keeping time.",
            )
            m <= 20 -> listOf(
                "20 minutes. A good moment to stop?",
                "20 min. Your eyes would love a break.",
                "20 minutes. One more, or done?",
            )
            m <= 30 -> listOf(
                "Half an hour. Stretch, drink some water?",
                "30 minutes today. You can stop here, easy.",
                "30 min. Look at something far away for 20 seconds?",
            )
            m <= 45 -> listOf(
                "45 minutes. Time for something you'll remember?",
                "45 min today. A short walk would feel great.",
                "45 minutes. You're allowed to close this.",
            )
            m <= 60 -> listOf(
                "1 hour today. That's a lot of your evening.",
                "An hour. Let's take a proper break?",
                "1 hour. Put the phone face down for 10 minutes?",
            )
            m <= 120 -> listOf(
                "$t today. Your future self says thanks for stopping.",
                "$t. Let's do one real thing before the next video.",
                "$t of scrolling. A break would feel good.",
            )
            else -> listOf(
                "$t today. Let's call it a day for scrolling.",
                "$t. The feed will still be here tomorrow.",
                "$t. Go do something that makes you proud.",
            )
        }
        return if (unit != null) base + "$t could have been $unit. No pressure, just saying." else base
    }

    fun roastLines(m: Int, t: String, exam: String?): List<String> {
        val unit = studyUnit(m, exam)
        val ex = examWord(exam)
        val study = exam != null && exam != "other"
        val base = when {
            m <= 10 -> listOf(
                "10 minutes. \"Just checking one thing\", sure.",
                "10 min. The algorithm says thank you.",
                "10 minutes gone. Just one more, right?",
                "10 min in. Instagram is having a great day.",
            )
            m <= 20 -> listOf(
                "20 minutes. Your thumb is doing more cardio than you.",
                "20 min of other people's lives. Yours is waiting.",
                "20 minutes of scrolling. Time for some real work?",
                "20 min. Even the reels are getting bored of you.",
            )
            m <= 30 -> listOf(
                "Half an hour. That was a whole episode of nothing.",
                "30 minutes. Your to-do list sent a missed call.",
                "30 min. So much scrolling, so little to show.",
                "30 minutes. The feed won. Want a rematch?",
            )
            m <= 45 -> listOf(
                "45 minutes. At this point you're unpaid staff.",
                "45 min. Your phone is warmer than your plans.",
                "45 minutes. The reels will never run out. You will.",
                "45 min of vacations that aren't yours.",
            )
            m <= 60 -> listOf(
                "1 hour. Buddy is filing a complaint.",
                "An hour. Instagram should be paying you rent.",
                "1 hour. Buddy looked at your screen time and cried.",
                "1 hour of scrolling. The feed is endless. You aren't.",
            )
            m <= 120 -> listOf(
                "$t. Even the algorithm thinks you should sleep.",
                "$t. Achievement unlocked: absolutely nothing.",
                "$t. Your thumb wants a holiday.",
                "$t. Plot twist: the next reel isn't better.",
            )
            else -> listOf(
                "$t. This is a part-time job now.",
                "$t. Buddy has seen things today.",
                "$t of scrolling. Legendary. Not in a good way.",
                "$t. Put it down before it becomes a full-time job.",
            )
        }
        val examLines = if (study) listOfNotNull(
            unit?.let { "$t = $it. Choose wisely." },
            "$t. Your $ex syllabus isn't scrolling.",
            "$t. The $ex rank list won't wait for reels.",
        ) else emptyList()
        return base + examLines
    }

    fun nightLines(t: String): List<String> = listOf(
        "It's late. Sleep is also preparation.",
        "$t today. Phone down, I'll be here tomorrow.",
        "Late-night scrolling borrows from tomorrow. Goodnight?",
        "Your brain files today's work while you sleep. Let it.",
        "Lights off, phone away. You did enough today.",
        "It's night. Fresh start tomorrow.",
    )

    fun kidLines(t: String): List<String> = listOf(
        "$t of videos. Great time for a break!",
        "Buddy is tired. Let's play something else?",
        "Your eyes did a lot of work. Let them rest!",
        "Time for a stretch: arms up high!",
        "How about a story or a game outside?",
        "Great job stopping now. You're a superstar!",
        "Break time? Let's play outside!",
        "Drink some water and rest your eyes.",
    )

    fun notificationTitle(m: Int) = "${hm(m)} of scrolling today"

    fun notificationBody(m: Int, exam: String?): String =
        studyUnit(m, exam)?.let { "That's about $it. A short break would feel good." }
            ?: "A short break would feel good. Buddy will keep time."
}
