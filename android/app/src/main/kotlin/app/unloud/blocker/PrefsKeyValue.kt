package app.unloud.blocker

import android.content.Context

class PrefsKeyValue(ctx: Context, name: String) : KeyValue {
    private val prefs = ctx.getSharedPreferences(name, Context.MODE_PRIVATE)

    override fun getString(key: String): String? = prefs.getString(key, null)

    override fun putString(
        key: String,
        value: String?,
    ) {
        prefs.edit().apply { if (value == null) remove(key) else putString(key, value) }.apply()
    }
}

/** RuleStore backed by the `unloud_rules` SharedPreferences file. */
fun RuleStore(ctx: Context): RuleStore = RuleStore(PrefsKeyValue(ctx.applicationContext, RuleStore.PREFS))
