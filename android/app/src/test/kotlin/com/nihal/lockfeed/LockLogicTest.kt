package com.nihal.lockfeed

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class LockLogicTest {
    private val self = "com.lockfeed.myapp"
    private val yt = "com.google.android.youtube"

    private fun r(screen: String, at: Long) = LeaveDetector.Event(screen, true, at)
    private fun s(screen: String, at: Long) = LeaveDetector.Event(screen, false, at)

    @Test fun leavingThroughRecentsCountsAfterTheGrace() {
        val d = LeaveDetector(1_200)
        assertFalse(d.update(null, yt, self, listOf(r("Main", 1_000)), now = 1_000))
        assertFalse(d.update(null, yt, self, listOf(s("Main", 5_000)), now = 5_100))
        assertFalse(d.update(null, yt, self, emptyList(), now = 5_800))
        assertTrue(d.update(null, yt, self, emptyList(), now = 6_300))
        // Only once.
        assertFalse(d.update(null, yt, self, emptyList(), now = 9_000))
    }

    @Test fun aScreenChangeInsideTheAppIsNotALeave() {
        val d = LeaveDetector(1_200)
        assertFalse(d.update(null, yt, self, listOf(r("Main", 1_000)), now = 1_000))
        // The next screen resumes first, then the old one stops a moment later; later polls only re-read the stop.
        assertFalse(d.update(null, yt, self, listOf(r("Watch", 5_000), s("Main", 5_600)), now = 5_700))
        assertFalse(d.update(null, yt, self, listOf(s("Main", 5_600)), now = 6_900))
        assertFalse(d.update(null, yt, self, emptyList(), now = 20_000))
    }

    @Test fun eventsSeenTwiceOrOutOfOrderDontConfuseIt() {
        val d = LeaveDetector(1_200)
        assertFalse(d.update(null, yt, self, listOf(s("Main", 5_000), r("Main", 1_000)), now = 5_100))
        // A re-read of the old resume doesn't bring the app back.
        assertFalse(d.update(null, yt, self, listOf(r("Main", 1_000)), now = 5_500))
        assertTrue(d.update(null, yt, self, emptyList(), now = 6_300))
    }

    @Test fun comingBackFromRecentsInTimeIsNotALeave() {
        val d = LeaveDetector(1_200)
        assertFalse(d.update(null, yt, self, listOf(r("Main", 1_000), s("Main", 5_000)), now = 5_100))
        assertFalse(d.update(yt, yt, self, listOf(r("Main", 5_800)), now = 5_900))
        assertFalse(d.update(null, yt, self, emptyList(), now = 9_000))
    }

    @Test fun anotherAppOpeningIsNotHandledAsALeave() {
        val d = LeaveDetector(1_200)
        assertFalse(d.update("com.whatsapp", yt, self, listOf(s("Main", 1_000)), now = 1_100))
    }

    @Test fun lockFeedItselfInFrontNeverCountsAsLeft() {
        val d = LeaveDetector(1_200)
        assertFalse(d.update(null, self, self, listOf(s("Main", 0)), now = 5_000))
        assertFalse(d.update(null, null, self, emptyList(), now = 9_000))
    }

    private val home = "com.google.android.apps.nexuslauncher"
    private val homes = setOf(home)

    @Test fun recentsAndStraightBackReturnsToTheApp() {
        val p = RecentsPeek()
        // Recents opens: the launcher resumes, YouTube logs nothing.
        assertNull(p.update(home, 10_000, yt, homes, emptyMap(), homeLeft = false))
        // The next polls re-read the same launcher event (front is the launcher by then).
        assertNull(p.update(home, 10_000, home, homes, emptyMap(), homeLeft = false))
        // Back to YouTube: the launcher pauses, nothing else resumes.
        assertEquals(yt, p.update(null, 0, home, homes, mapOf(home to 14_000L), homeLeft = true))
        // Only once.
        assertNull(p.update(null, 0, home, homes, mapOf(home to 14_000L), homeLeft = true))
    }

    @Test fun pressingHomeIsNotARecentsPeek() {
        val p = RecentsPeek()
        assertNull(p.update(home, 10_000, yt, homes, mapOf(yt to 9_990L), homeLeft = false))
        assertNull(p.update(null, 0, home, homes, mapOf(home to 30_000L), homeLeft = true))
    }

    @Test fun aLateLoggedPauseStillCountsAsHome() {
        val p = RecentsPeek()
        assertNull(p.update(home, 10_000, yt, homes, emptyMap(), homeLeft = false))
        assertNull(p.update(null, 0, home, homes, mapOf(yt to 10_050L), homeLeft = false))
        assertNull(p.update(null, 0, home, homes, mapOf(home to 30_000L), homeLeft = true))
    }

    @Test fun pickingAnotherAppFromRecentsGoesThere() {
        val p = RecentsPeek()
        assertNull(p.update(home, 10_000, yt, homes, emptyMap(), homeLeft = false))
        assertNull(p.update("com.whatsapp", 12_000, home, homes, mapOf(home to 12_000L), homeLeft = false))
        assertNull(p.update(null, 0, "com.whatsapp", homes, emptyMap(), homeLeft = false))
    }

    @Test fun screenOffForgetsThePeek() {
        val p = RecentsPeek()
        assertNull(p.update(home, 10_000, yt, homes, emptyMap(), homeLeft = false))
        p.reset()
        assertNull(p.update(null, 0, home, homes, mapOf(home to 14_000L), homeLeft = true))
    }

    @Test fun scheduleWindowWrapsPastMidnight() {
        val night = 22 * 60
        val morning = 7 * 60
        assertTrue(LockStore.inWindow(23 * 60, night, morning))
        assertTrue(LockStore.inWindow(3 * 60, night, morning))
        assertFalse(LockStore.inWindow(12 * 60, night, morning))
        assertFalse(LockStore.inWindow(morning, night, morning))
        assertTrue(LockStore.inWindow(9 * 60, 9 * 60, 17 * 60))
        assertFalse(LockStore.inWindow(17 * 60, 9 * 60, 17 * 60))
        assertTrue(LockStore.inWindow(5, 600, 600))
    }
}
