package app.unloud.blocker

import app.unloud.blocker.AppEvent.Type.PAUSED
import app.unloud.blocker.AppEvent.Type.RESUMED
import org.junit.Assert.assertEquals
import org.junit.Test

class UsageMathTest {
    private val min = 60_000L
    private val ig = "ig"
    private val yt = "yt"

    @Test fun `pairs resumed with paused`() {
        val ev = listOf(AppEvent(ig, 10 * min, RESUMED), AppEvent(ig, 25 * min, PAUSED))
        val iv = UsageMath.intervals(ev, 0, 60 * min)
        assertEquals(listOf(Interval(ig, 10 * min, 25 * min)), iv)
        assertEquals(mapOf(ig to 15), UsageMath.minutesByApp(iv))
    }

    @Test fun `an app still open counts up to now`() {
        val iv = UsageMath.intervals(listOf(AppEvent(ig, 50 * min, RESUMED)), 0, 60 * min)
        assertEquals(10, UsageMath.minutesByApp(iv)[ig])
    }

    @Test fun `app opened before midnight counts from midnight`() {
        val iv = UsageMath.intervals(listOf(AppEvent(ig, 5 * min, PAUSED)), 0, 60 * min)
        assertEquals(listOf(Interval(ig, 0, 5 * min)), iv)
    }

    @Test fun `duplicate resumes keep the first start`() {
        val ev =
            listOf(
                AppEvent(ig, 10 * min, RESUMED),
                AppEvent(ig, 12 * min, RESUMED),
                AppEvent(ig, 20 * min, PAUSED),
            )
        assertEquals(10, UsageMath.minutesByApp(UsageMath.intervals(ev, 0, 60 * min))[ig])
    }

    @Test fun `stray pause after a closed interval is ignored`() {
        val ev =
            listOf(
                AppEvent(ig, 10 * min, RESUMED),
                AppEvent(ig, 20 * min, PAUSED),
                AppEvent(ig, 21 * min, PAUSED),
            )
        assertEquals(10, UsageMath.minutesByApp(UsageMath.intervals(ev, 0, 60 * min))[ig])
    }

    @Test fun `apps are tracked separately and unsorted input is sorted`() {
        val ev =
            listOf(
                AppEvent(yt, 40 * min, PAUSED),
                AppEvent(ig, 10 * min, RESUMED),
                AppEvent(yt, 30 * min, RESUMED),
                AppEvent(ig, 20 * min, PAUSED),
            )
        assertEquals(mapOf(ig to 10, yt to 10), UsageMath.minutesByApp(UsageMath.intervals(ev, 0, 60 * min)))
    }

    @Test fun `merge joins gaps under 30 seconds per app`() {
        val iv =
            listOf(
                Interval(ig, 0, 10 * min),
                Interval(ig, 10 * min + 20_000, 15 * min),
                Interval(ig, 20 * min, 25 * min),
                Interval(yt, 10 * min, 12 * min),
            )
        assertEquals(
            listOf(Interval(ig, 0, 15 * min), Interval(yt, 10 * min, 12 * min), Interval(ig, 20 * min, 25 * min)),
            UsageMath.merge(iv),
        )
    }
}
