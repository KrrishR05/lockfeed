package com.nihal.lockfeed

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.random.Random

class BuddyLinesTest {
    @Test
    fun milestonesAreReachedOnceEach() {
        assertNull(BuddyLines.crossed(9, 0))
        assertEquals(10, BuddyLines.crossed(10, 0))
        assertNull(BuddyLines.crossed(12, 10))
        assertEquals(45, BuddyLines.crossed(50, 30))
        assertEquals(240, BuddyLines.crossed(250, 180))
        assertEquals(300, BuddyLines.crossed(305, 240))
    }

    @Test
    fun notificationsOnlyAtBigSteps() {
        assertFalse(BuddyLines.notifies(30))
        assertTrue(BuddyLines.notifies(60))
        assertFalse(BuddyLines.notifies(90))
        assertTrue(BuddyLines.notifies(120))
        assertTrue(BuddyLines.notifies(240))
    }

    @Test
    fun kidsAndNightAreAlwaysGentle() {
        val rnd = Random(1)
        repeat(50) {
            val kid = BuddyLines.line(60, BuddyLines.TONE_ROAST, 15, "jee_main", kid = true, rnd = rnd)
            assertTrue(kid in BuddyLines.kidLines("1 h"))
            val night = BuddyLines.line(60, BuddyLines.TONE_ROAST, 1, "jee_main", kid = false, rnd = rnd)
            assertTrue(night in BuddyLines.nightLines("1 h"))
        }
    }

    @Test
    fun roastModeMixesInKindLines() {
        val rnd = Random(2)
        val lines = List(9) { BuddyLines.line(30, BuddyLines.TONE_ROAST, 15, null, kid = false, rnd = rnd) }
        val kind = BuddyLines.kindLines(30, "30 min", null).toSet()
        assertEquals(3, lines.count { it in kind })
    }

    @Test
    fun examUnitsShowForStudents() {
        assertTrue(BuddyLines.kindLines(60, "1 h", "neet").any { "4 mock tests" in it })
        assertTrue(BuddyLines.kindLines(10, "10 min", "upsc").any { "20 practice questions" in it })
        assertFalse(BuddyLines.kindLines(60, "1 h", null).any { "mock" in it })
        assertEquals("1 h 30 min", BuddyLines.hm(90))
        assertEquals("2 h", BuddyLines.hm(120))
    }
}
