package com.nihal.lockfeed

import java.util.Calendar
import kotlin.random.Random

/**
 * When Buddy speaks up about how much you've scrolled today, and what he says. Pure logic, no Android.
 * A milestone is reached once per day: [crossed] returns the highest one passed that wasn't announced yet.
 */
object ReelMilestones {
    /** Every 10 reels up to 100, then wider steps. */
    private val FIXED = listOf(5, 10, 20, 30, 40, 50, 60, 75, 90, 100, 125, 150, 175, 200, 250, 300, 350, 400, 500, 600, 750, 1000)

    /** Past 1000, every 250 reels. */
    private fun all(upTo: Int): List<Int> {
        val out = FIXED.toMutableList()
        var m = 1250
        while (m <= upTo) { out.add(m); m += 250 }
        return out
    }

    /** Highest milestone <= [count] that is above [done], or null. */
    fun crossed(count: Int, done: Int): Int? = all(count).lastOrNull { it <= count && it > done }

    /** A notification (not just the cloud) from 100 reels, but only at a few big steps so it never nags. */
    fun notifies(m: Int): Boolean = m == 100 || m == 300 || m == 500 || m >= 1000

    /** Rough time spent: about 22 seconds a reel. */
    fun minutes(count: Int): Int = count * 22 / 60

    fun hm(mins: Int): String = if (mins < 60) "$mins min" else "${mins / 60}h ${mins % 60}m"

    fun fmt(n: Int): String = if (n >= 1000) "${n / 1000},%03d".format(n % 1000) else n.toString()

    private var last = ""

    /** Pick a line that isn't the one Buddy just said. */
    private fun pick(lines: List<String>): String {
        val choices = lines.filter { it != last }.ifEmpty { lines }
        return choices[Random.nextInt(choices.size)].also { last = it }
    }

    /** Short and friendly: this goes in a small cloud next to the counter. */
    fun cloudText(m: Int, hour: Int = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)): String {
        val t = hm(minutes(m))
        // Late night gets its own lines once you're scrolling a while.
        if ((hour >= 23 || hour < 5) && m >= 20) {
            return pick(listOf(
                "$m reels and it's late. Sleep wins tomorrow.",
                "It's past bedtime. Your brain wants rest, not reels.",
                "Night scrolling steals tomorrow's energy. Goodnight?",
                "$m reels at this hour? Let's sleep, champ.",
                "Phone down, lights off. I'll keep count tomorrow.",
            ))
        }
        return when {
            m <= 5 -> pick(listOf(
                "Hi! I'm counting. Have fun 👀",
                "5 reels. I'm watching with you!",
                "Warming up? I'll keep count.",
            ))
            m <= 10 -> pick(listOf(
                "10 reels. Still having fun?",
                "10 done. Remember why you opened this?",
                "Double digits already!",
            ))
            m <= 20 -> pick(listOf(
                "20 reels. Still fun?",
                "20 reels. One more, or one less?",
                "That's 20. Blink a few times for me.",
                "20 reels, about $t. Worth it?",
            ))
            m <= 30 -> pick(listOf(
                "30 reels. Quick water break?",
                "30! My counting finger is tired.",
                "30 reels. Your thumb deserves a rest.",
            ))
            m <= 40 -> pick(listOf(
                "40 reels. Eyes tired?",
                "40 reels. Look at something far away for 20 seconds?",
                "40 already. Time flies here, huh?",
            ))
            m <= 50 -> pick(listOf(
                "Half a hundred! About $t gone.",
                "50 reels. Could've learned 5 new words.",
                "50 reels. Stand up and stretch?",
            ))
            m <= 75 -> pick(listOf(
                "$m already. Stretch your thumbs?",
                "$m reels. I'm getting dizzy 😵",
                "$m reels is about $t. Hmm.",
                "Still here? Your goals miss you.",
            ))
            m <= 90 -> pick(listOf(
                "$m reels. That's about $t. Almost a hundred!",
                "$m reels. Your eyes deserve a break.",
                "$m. Want to stop before 100?",
            ))
            m <= 100 -> pick(listOf(
                "100 reels. That's a lot!",
                "100! That's about $t of your day.",
                "A century of reels. Break time?",
                "100 reels. Imagine 100 practice questions instead.",
            ))
            m <= 150 -> pick(listOf(
                "$m reels. Time for a short break?",
                "$m reels. I'm worried about you 🥺",
                "$m reels, about $t. Let's do something else?",
            ))
            m <= 300 -> pick(listOf(
                "$m reels is about $t. Take a break?",
                "$m reels. Your future self says: enough!",
                "$m reels. Go outside for 5 minutes?",
                "$m. I've stopped being impressed. Break?",
            ))
            m < 1000 -> pick(listOf(
                "$m reels is about $t. Take a break?",
                "$m reels. That's a whole movie of scrolling.",
                "$m reels. Let's put the phone down for a bit.",
            ))
            else -> pick(listOf(
                "${fmt(m)} reels. Let's put the phone down.",
                "${fmt(m)} reels, about $t. Please rest.",
            ))
        }
    }

    fun notificationBody(count: Int): String =
        "About ${hm(minutes(count))} of scrolling. A short break would feel good."
}
