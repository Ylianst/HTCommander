package com.meshcentral.htcommander

import android.location.Location
import java.util.concurrent.CopyOnWriteArraySet

object CarMapState {
    data class Point(val latitude: Double, val longitude: Double)
    data class Station(
        val callsign: String,
        val point: Point,
        val time: Long,
        val comment: String,
        val internet: Boolean,
        val glyph: Int,
        val badge: String,
        val overlay: String,
        val track: List<Point>,
    )

    var stations: List<Station> = emptyList()
        private set
    var ownPosition: Point? = null
        private set
    var tileUrl: String? = null
        private set
    var attribution: String = ""
        private set
    var error: String? = null
        private set
    private val listeners = CopyOnWriteArraySet<() -> Unit>()

    fun addListener(listener: () -> Unit) { listeners.add(listener) }
    fun removeListener(listener: () -> Unit) { listeners.remove(listener) }

    fun update(map: Map<*, *>) {
        stations = (map["stations"] as? List<*>).orEmpty().mapNotNull { item ->
            val m = item as? Map<*, *> ?: return@mapNotNull null
            val callsign = m["callsign"] as? String ?: return@mapNotNull null
            val point = point(listOf(m["latitude"], m["longitude"]))
                ?: return@mapNotNull null
            Station(
                callsign, point, (m["time"] as? Number)?.toLong() ?: 0,
                m["comment"] as? String ?: "", m["internet"] == true,
                (m["glyph"] as? Number)?.toInt() ?: 0,
                m["badge"] as? String ?: "", m["overlay"] as? String ?: "",
                (m["track"] as? List<*>).orEmpty().mapNotNull { point(it) },
            )
        }
        ownPosition = point(map["ownPosition"])
        tileUrl = map["tileUrl"] as? String
        attribution = map["attribution"] as? String ?: ""
        error = map["error"] as? String
        listeners.forEach { it() }
    }

    private fun point(value: Any?): Point? {
        val p = value as? List<*> ?: return null
        val lat = (p.getOrNull(0) as? Number)?.toDouble() ?: return null
        val lon = (p.getOrNull(1) as? Number)?.toDouble() ?: return null
        return if (lat.isFinite() && lon.isFinite() &&
            lat in -90.0..90.0 && lon in -180.0..180.0
        ) Point(lat, lon) else null
    }

    fun distance(a: Point, b: Point): Float {
        val result = FloatArray(1)
        Location.distanceBetween(a.latitude, a.longitude, b.latitude, b.longitude, result)
        return result[0]
    }
}
