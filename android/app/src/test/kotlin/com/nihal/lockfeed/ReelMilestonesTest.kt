package com.nihal.lockfeed

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class ReelMilestonesTest {
    @Test fun nothingBeforeTheFirstMilestone() {
        assertNull(ReelMilestones.crossed(4, 0))
    }

    @Test fun eachMilestoneIsAnnouncedOnce() {
        assertEquals(5, ReelMilestones.crossed(5, 0))
        assertEquals(10, ReelMilestones.crossed(10, 5))
        assertNull(ReelMilestones.crossed(11, 10))
        assertEquals(20, ReelMilestones.crossed(20, 10))
    }

    @Test fun jumpingPastSeveralAnnouncesOnlyTheHighest() {
        assertEquals(75, ReelMilestones.crossed(80, 0))
        assertEquals(100, ReelMilestones.crossed(101, 90))
    }

    @Test fun continuesEveryTwoFiftyPastAThousand() {
        assertEquals(1000, ReelMilestones.crossed(1200, 750))
        assertEquals(1250, ReelMilestones.crossed(1250, 1000))
        assertNull(ReelMilestones.crossed(1499, 1250))
        assertEquals(5000, ReelMilestones.crossed(5000, 4750))
    }

    @Test fun notificationsOnlyAtBigSteps() {
        assertFalse(ReelMilestones.notifies(20))
        assertFalse(ReelMilestones.notifies(75))
        assertTrue(ReelMilestones.notifies(100))
        assertFalse(ReelMilestones.notifies(150))
        assertTrue(ReelMilestones.notifies(300))
        assertTrue(ReelMilestones.notifies(500))
        assertFalse(ReelMilestones.notifies(750))
        assertTrue(ReelMilestones.notifies(1000))
    }

    @Test fun linesFitTheCountAndDontRepeat() {
        val noon = 12
        val a = ReelMilestones.cloudText(100, noon)
        assertTrue(a.contains("100") || a.contains("century"))
        val b = ReelMilestones.cloudText(100, noon)
        assertNotEquals(a, b)
        assertTrue(ReelMilestones.cloudText(1000, noon).startsWith("1,000 reels"))
    }

    @Test fun lateNightHasItsOwnLines() {
        val t = ReelMilestones.cloudText(40, 1)
        assertTrue(t.contains("late") || t.contains("bed") || t.contains("Night") || t.contains("sleep") || t.contains("lights"))
    }

    @Test fun notificationBody() {
        assertEquals("About 1h 50m of scrolling. A short break would feel good.", ReelMilestones.notificationBody(300))
    }
}
