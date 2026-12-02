package com.meshcentral.htcommander

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorMatrixColorFilter
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Typeface
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.util.LruCache
import android.view.Surface
import androidx.car.app.CarContext
import androidx.car.app.SurfaceCallback
import androidx.car.app.SurfaceContainer
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest
import java.util.concurrent.Executors
import kotlin.math.*

/** Raster XYZ renderer for the car surface; never renders phone UI into the map. */
class CarMapRenderer(
    private val context: CarContext,
    private val center: () -> CarMapState.Point?,
    private val ownPosition: () -> CarMapState.Point?,
    private val selected: String?,
    initialZoom: Int,
    private val reportError: (String?) -> Unit,
) : SurfaceCallback {
    private val handler = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()
    private val tiles = LruCache<String, Bitmap>(96)
    private val nightFilter = ColorMatrixColorFilter(floatArrayOf(
        -0.2126f, -0.7152f, -0.0722f, 0f, 255f,
        -0.2126f, -0.7152f, -0.0722f, 0f, 255f,
        -0.2126f, -0.7152f, -0.0722f, 0f, 255f,
        0f, 0f, 0f, 1f, 0f,
    ))
    private val pending = mutableSetOf<String>()
    private val retryAfter = mutableMapOf<String, Long>()
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
    private val symbols = Typeface.createFromAsset(
        context.assets, "flutter_assets/fonts/MaterialIcons-Regular.otf",
    )
    private var surface: Surface? = null
    private var width = 0
    private var height = 0
    private var visible = Rect()
    private var stable = Rect()
    private var closed = false
    private var zoom = initialZoom
    private var lastSource: String? = null
    private var density = 1f
    private val cache = File(context.cacheDir, "car-map-tiles")

    override fun onSurfaceAvailable(surfaceContainer: SurfaceContainer) {
        if (surface !== surfaceContainer.surface) surface?.release()
        surface = surfaceContainer.surface
        width = surfaceContainer.width
        height = surfaceContainer.height
        density = (surfaceContainer.dpi / 160f).coerceAtLeast(1f)
        draw()
    }

    override fun onSurfaceDestroyed(surfaceContainer: SurfaceContainer) {
        surfaceContainer.surface?.release()
        if (surface === surfaceContainer.surface) surface = null
    }

    override fun onVisibleAreaChanged(visibleArea: Rect) {
        visible = Rect(visibleArea)
        draw()
    }

    override fun onStableAreaChanged(stableArea: Rect) {
        stable = Rect(stableArea)
        draw()
    }

    fun zoom(delta: Int): Int {
        zoom = (zoom + delta).coerceIn(3, 18)
        draw()
        return zoom
    }

    fun close() {
        closed = true
        worker.shutdownNow()
        handler.removeCallbacksAndMessages(null)
        surface?.release()
        surface = null
        tiles.evictAll()
    }

    private fun world(point: CarMapState.Point): Pair<Double, Double> {
        val size = 256.0 * (1 shl zoom)
        val lat = Math.toRadians(point.latitude.coerceIn(-85.05112878, 85.05112878))
        return Pair(
            (point.longitude + 180) / 360 * size,
            (1 - ln(tan(lat) + 1 / cos(lat)) / PI) / 2 * size,
        )
    }

    fun draw() {
        if (closed) return
        val target = surface ?: return
        if (!target.isValid || width <= 0 || height <= 0) return
        try {
            val canvas = target.lockCanvas(null)
            try {
                render(canvas)
            } finally {
                target.unlockCanvasAndPost(canvas)
            }
        } catch (error: Surface.OutOfResourcesException) {
            Log.e("CarMap", "Unable to draw car map", error)
            reportError("Unable to draw the car map.")
        } catch (error: IllegalArgumentException) {
            Log.e("CarMap", "Car map surface is unavailable", error)
            reportError("Car map display is unavailable.")
        }
    }

    private fun render(canvas: Canvas) {
        if (lastSource != CarMapState.tileUrl) {
            lastSource = CarMapState.tileUrl
            retryAfter.clear()
            reportError(null)
        }
        canvas.drawColor(if (context.isDarkMode) Color.rgb(32, 35, 38) else Color.rgb(230, 233, 235))
        val area = if (!stable.isEmpty) stable else if (!visible.isEmpty) visible
            else Rect(0, 0, width, height)
        val origin = center()
        if (origin != null) {
            val (cx, cy) = world(origin)
            // Keep the entire visible tile grid smaller than the memory cache.
            val scale = max(density.toDouble(), max(width, height) / 1536.0)
            val left = cx - area.exactCenterX() / scale
            val top = cy - area.exactCenterY() / scale
            val count = 1 shl zoom
            val source = CarMapState.tileUrl
            if (source != null) {
                for (y in floor(top / 256).toInt()..floor((top + height / scale) / 256).toInt()) {
                    if (y !in 0 until count) continue
                    for (x in floor(left / 256).toInt()..floor((left + width / scale) / 256).toInt()) {
                        val wrappedX = ((x % count) + count) % count
                        val url = source.replace("{z}", "$zoom")
                            .replace("{x}", "$wrappedX").replace("{y}", "$y")
                        val bitmap = tiles.get(url)
                        if (bitmap == null) requestTile(url) else {
                            paint.colorFilter = if (context.isDarkMode) nightFilter else null
                            canvas.drawBitmap(bitmap, null, RectF(
                                ((x * 256 - left) * scale).toFloat(),
                                ((y * 256 - top) * scale).toFloat(),
                                (((x + 1) * 256 - left) * scale).toFloat(),
                                (((y + 1) * 256 - top) * scale).toFloat(),
                            ), paint)
                        }
                    }
                }
            }
            paint.colorFilter = null
            fun screen(p: CarMapState.Point): Pair<Float, Float> {
                val (wx, wy) = world(p)
                val size = 256.0 * count
                val dx = ((wx - cx + size / 2) % size + size) % size - size / 2
                return Pair(
                    (area.exactCenterX() + dx * scale).toFloat(),
                    (area.exactCenterY() + (wy - cy) * scale).toFloat(),
                )
            }
            val stations = CarMapState.stations.filter { selected == null || it.callsign == selected }
            paint.typeface = Typeface.DEFAULT
            paint.color = Color.RED
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 2 * density
            for (station in stations) {
                val path = Path()
                var previousX: Float? = null
                for (point in station.track) {
                    val (x, y) = screen(point)
                    if (previousX == null || abs(x - previousX) > 256.0 * count * scale / 2) path.moveTo(x, y)
                    else path.lineTo(x, y)
                    previousX = x
                }
                canvas.drawPath(path, paint)
            }
            paint.style = Paint.Style.FILL
            for (station in stations) {
                val (x, y) = screen(station.point)
                if (x < -40 * density || y < -40 * density ||
                    x > width + 40 * density || y > height + 40 * density
                ) continue
                paint.color = Color.WHITE
                canvas.drawCircle(x, y, 17 * density, paint)
                paint.color = Color.rgb(0, 92, 130)
                paint.textAlign = Paint.Align.CENTER
                paint.textSize = 26 * density
                paint.typeface = symbols
                if (station.badge.isNotEmpty()) {
                    paint.typeface = Typeface.DEFAULT_BOLD
                    canvas.drawText(station.badge, x, y + 9 * density, paint)
                } else if (Character.isValidCodePoint(station.glyph)) {
                    canvas.drawText(String(Character.toChars(station.glyph)), x, y + 9 * density, paint)
                }
                paint.typeface = Typeface.DEFAULT_BOLD
                paint.textSize = 12 * density
                if (station.overlay.isNotEmpty()) {
                    canvas.drawText(station.overlay, x + 12 * density, y - 10 * density, paint)
                }
                outlinedText(canvas, station.callsign, x, y + 31 * density)
            }
            ownPosition()?.let {
                val (x, y) = screen(it)
                paint.color = Color.WHITE
                canvas.drawCircle(x, y, 9 * density, paint)
                paint.color = Color.BLUE
                canvas.drawCircle(x, y, 6 * density, paint)
            }
        }
        paint.typeface = Typeface.DEFAULT
        paint.textSize = 12 * density
        paint.textAlign = Paint.Align.RIGHT
        outlinedText(canvas, CarMapState.attribution, area.right - 8 * density, area.bottom - 8 * density)
    }

    private fun outlinedText(canvas: Canvas, text: String, x: Float, y: Float) {
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = 3 * density
        paint.color = Color.WHITE
        canvas.drawText(text, x, y, paint)
        paint.style = Paint.Style.FILL
        paint.color = Color.BLACK
        canvas.drawText(text, x, y, paint)
    }

    private fun requestTile(url: String) {
        if (pending.size >= 96 || url in pending ||
            (retryAfter[url] ?: 0) > System.currentTimeMillis()
        ) return
        pending.add(url)
        val sourceAtRequest = CarMapState.tileUrl
        worker.execute {
            var bitmap: Bitmap? = null
            var errorMessage: String? = null
            try {
                val key = MessageDigest.getInstance("SHA-256").digest(url.toByteArray())
                    .joinToString("") { "%02x".format(it) }
                val file = File(cache, key)
                if (file.exists() && file.lastModified() > System.currentTimeMillis()) {
                    bitmap = decodeTile(file.inputStream().use { it.readBytesBounded() })
                }
                if (bitmap == null && !closed) {
                    val connection = URL(url).openConnection() as? HttpURLConnection
                        ?: throw IOException("Map tiles require an HTTP connection")
                    try {
                        connection.connectTimeout = 8000
                        connection.readTimeout = 8000
                        connection.setRequestProperty("User-Agent", "HTCommander/AndroidAuto (github.com/Ylianst/HTCommander)")
                        if (connection.responseCode != HttpURLConnection.HTTP_OK) {
                            throw IOException("Map server returned HTTP ${connection.responseCode}")
                        }
                        // Bound downloads before decoding an untrusted custom tile.
                        val bytes = connection.inputStream.use { it.readBytesBounded() }
                        bitmap = decodeTile(bytes)
                        val control = connection.getHeaderField("Cache-Control").orEmpty()
                        if (!control.contains("no-store", ignoreCase = true)) {
                            if (!cache.isDirectory && !cache.mkdirs()) throw IOException("Cannot create map cache")
                            val maxAge = Regex("max-age=(\\d+)").find(control)?.groupValues?.get(1)?.toLongOrNull()
                            val expiry = if (control.contains("no-cache", ignoreCase = true)) 0L
                                else maxAge?.let { System.currentTimeMillis() + it.coerceAtMost(2592000) * 1000 }
                                    ?: connection.getHeaderFieldDate("Expires", System.currentTimeMillis() + 604800000)
                            file.writeBytes(bytes)
                            if (!file.setLastModified(expiry)) throw IOException("Cannot set map cache expiry")
                            // Keep the car's disk cache bounded to 256 tiles.
                            val files = cache.listFiles().orEmpty()
                            if (files.size > 256) files.sortedBy { it.lastModified() }
                                .take(files.size - 256).forEach {
                                    if (!it.delete()) Log.w("CarMap", "Unable to prune cached tile")
                                }
                        }
                    } finally {
                        connection.disconnect()
                    }
                }
            } catch (error: IOException) {
                Log.w("CarMap", "Tile loading failed: ${error.javaClass.simpleName}")
                errorMessage = "Map tiles unavailable. Check the connection and Settings > Map."
            } finally {
                val loaded = bitmap
                val message = errorMessage
                handler.post {
                    if (!closed) {
                        pending.remove(url)
                        if (loaded != null) {
                            tiles.put(url, loaded)
                            retryAfter.remove(url)
                        }
                        retryAfter.entries.removeAll { it.value <= System.currentTimeMillis() }
                        if (message != null && sourceAtRequest == CarMapState.tileUrl) {
                            retryAfter[url] = System.currentTimeMillis() + 30000
                        }
                        if (retryAfter.size > 256) {
                            retryAfter.minByOrNull { it.value }?.key?.let { retryAfter.remove(it) }
                        }
                        reportError(if (retryAfter.isEmpty()) null else
                            "Map tiles unavailable. Check the connection and Settings > Map.")
                        draw()
                    }
                }
            }
        }
    }

    private fun decodeTile(bytes: ByteArray): Bitmap {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
        if (bounds.outWidth !in 1..1024 || bounds.outHeight !in 1..1024) {
            throw IOException("Map server returned an invalid raster tile")
        }
        val options = BitmapFactory.Options().apply {
            inSampleSize = 1
            while (max(bounds.outWidth, bounds.outHeight) / inSampleSize > 256) {
                inSampleSize *= 2
            }
        }
        return BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
            ?: throw IOException("Map server returned an unreadable raster tile")
    }

    private fun java.io.InputStream.readBytesBounded(): ByteArray {
        val output = java.io.ByteArrayOutputStream()
        val buffer = ByteArray(8192)
        while (true) {
            val count = read(buffer)
            if (count < 0) break
            if (output.size() + count > 2 * 1024 * 1024) throw IOException("Raster tile exceeds 2 MiB")
            output.write(buffer, 0, count)
        }
        return output.toByteArray()
    }
}
