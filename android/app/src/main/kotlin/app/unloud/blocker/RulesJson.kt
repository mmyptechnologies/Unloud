// Rules JSON (docs/03-architecture.md "Rules JSON") ⇄ Kotlin models.
package app.unloud.blocker

import org.json.JSONArray
import org.json.JSONObject
import java.time.LocalTime

object RulesJson {
    fun parse(json: String?): Rules {
        if (json.isNullOrBlank()) return Rules.EMPTY
        val o = JSONObject(json)
        val loud = o.optJSONArray("loudApps").strings().toSet()
        val limits = HashMap<String, Int>()
        o.optJSONObject("limits")?.let { l -> l.keys().forEach { k -> limits[k] = l.getInt(k) } }
        val windows = ArrayList<QuietWindow>()
        val qh = o.optJSONArray("quietHours") ?: JSONArray()
        for (i in 0 until qh.length()) {
            val w = qh.getJSONObject(i)
            val apps = w.opt("apps")
            windows +=
                QuietWindow(
                    id = w.optString("id", "w$i"),
                    name = w.optString("name"),
                    start = LocalTime.parse(w.getString("start")),
                    end = LocalTime.parse(w.getString("end")),
                    days = w.optJSONArray("days").ints().toSet(),
                    enabled = w.optBoolean("enabled", true),
                    apps = if (apps is JSONArray) apps.strings().toSet() else null,
                )
        }
        return Rules(
            loudApps = loud,
            limitsMin = limits,
            quietHours = windows,
            strict = o.optBoolean("strict", false),
            maxUnlocksPerDay = o.optInt("maxUnlocksPerDay", 3),
            pro = o.optBoolean("pro", false),
        )
    }

    private fun JSONArray?.strings(): List<String> = if (this == null) emptyList() else (0 until length()).map { getString(it) }

    private fun JSONArray?.ints(): List<Int> = if (this == null) emptyList() else (0 until length()).map { getInt(it) }
}
