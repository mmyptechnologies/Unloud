// Re-checks whether the app behind the pause screen is still blocked, so the
// screen closes itself when Go quiet ends, quiet hours finish, or an unlock
// starts. Without this the pause screen (or its overlay) could linger with
// nothing to show: a plain dark screen over the app.
package app.unloud.blocker

import android.content.Context
import java.time.ZonedDateTime

object ShieldCheck {
    fun stillBlocked(ctx: Context): Boolean {
        val pkg = ShieldState.pkg ?: return false
        val store = RuleStore(ctx)
        val rules = store.rules()
        val used = if (pkg in rules.loudApps) UsageRepo(ctx).todayMinutes(pkg) else 0
        return RuleEngine.decide(
            pkg = pkg,
            now = ZonedDateTime.now(),
            rules = rules,
            usedMinToday = used,
            unlockUntilMs = store.unlockUntil(pkg),
            focus = store.focus(),
        ) is Decision.Block
    }
}
