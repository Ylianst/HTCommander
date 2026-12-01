package com.meshcentral.htcommander

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.car.app.AppManager
import androidx.car.app.CarContext
import androidx.car.app.CarToast
import androidx.car.app.Screen
import androidx.car.app.model.*
import androidx.car.app.navigation.model.MapController
import androidx.car.app.navigation.model.MapWithContentTemplate
import androidx.car.app.constraints.ConstraintManager
import androidx.core.graphics.drawable.IconCompat
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import java.util.Locale

class AprsMapScreen(
    carContext: CarContext,
    private val callsign: String? = null,
) : Screen(carContext), DefaultLifecycleObserver, LocationListener {
    private var renderer: CarMapRenderer? = null
    private val locationManager = carContext.getSystemService(LocationManager::class.java)
    private var phoneLocation: Location? = null
    private var mapError: String? = null
    private var zoom = 12
    private val handler = Handler(Looper.getMainLooper())
    private val refresh = object : Runnable {
        override fun run() {
            update()
            handler.postDelayed(this, 30000)
        }
    }
    private val listener: () -> Unit = { update() }

    init { lifecycle.addObserver(this) }

    private fun ownPosition(): CarMapState.Point? {
        val location = phoneLocation
        if (location != null &&
            android.os.SystemClock.elapsedRealtimeNanos() - location.elapsedRealtimeNanos < 120000000000L
        ) return CarMapState.Point(location.latitude, location.longitude)
        return CarMapState.ownPosition
    }

    private fun station(): CarMapState.Station? =
        CarMapState.stations.firstOrNull { it.callsign == callsign }

    override fun onStart(owner: LifecycleOwner) {
        CarMapState.addListener(listener)
        renderer = CarMapRenderer(
            carContext,
            { station()?.point ?: ownPosition() ?: CarMapState.stations.maxByOrNull { it.time }?.point },
            { ownPosition() }, callsign, zoom,
            { error ->
                if (mapError != error) {
                    mapError = error
                    invalidate()
                }
            },
        )
        carContext.getCarService(AppManager::class.java).setSurfaceCallback(renderer)
        startLocation()
        handler.post(refresh)
    }

    override fun onStop(owner: LifecycleOwner) {
        CarMapState.removeListener(listener)
        handler.removeCallbacksAndMessages(null)
        locationManager?.removeUpdates(this)
        carContext.getCarService(AppManager::class.java).setSurfaceCallback(null)
        renderer?.close()
        renderer = null
    }

    private fun update() {
        renderer?.draw()
        invalidate()
    }

    private fun startLocation() {
        val fine = carContext.checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
        val coarse = carContext.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
        if (!fine && !coarse) return
        try {
            for (provider in listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER)) {
                if (!fine && provider == LocationManager.GPS_PROVIDER) continue
                if (locationManager?.isProviderEnabled(provider) != true) continue
                val last = locationManager.getLastKnownLocation(provider)
                if (last != null && (phoneLocation == null ||
                    last.elapsedRealtimeNanos > phoneLocation!!.elapsedRealtimeNanos)
                ) phoneLocation = last
                locationManager.requestLocationUpdates(provider, 5000, 10f, this, Looper.getMainLooper())
            }
        } catch (error: SecurityException) {
            Log.w("CarMap", "Location access denied", error)
            mapError = "Location access unavailable. Check phone permissions when safely parked."
        }
    }

    override fun onLocationChanged(location: Location) {
        phoneLocation = location
        update()
    }
    override fun onProviderEnabled(provider: String) { update() }
    override fun onProviderDisabled(provider: String) {
        phoneLocation = null
        update()
    }
    @Deprecated("Required for older Android versions")
    override fun onStatusChanged(provider: String?, status: Int, extras: Bundle?) {}

    override fun onGetTemplate(): Template {
        val content = if (callsign == null) nearbyTemplate() else stationTemplate()
        val zoomActions = ActionStrip.Builder()
            .addAction(zoomAction(true))
            .addAction(zoomAction(false))
            .build()
        val radio = Action.Builder()
            .setTitle("Radio")
            .setOnClickListener { screenManager.push(RadioStatusScreen(carContext)) }
            .build()
        return MapWithContentTemplate.Builder()
            .setContentTemplate(content)
            .setActionStrip(ActionStrip.Builder().addAction(radio).build())
            .setMapController(MapController.Builder().setMapActionStrip(zoomActions).build())
            .build()
    }

    private fun nearbyTemplate(): Template {
        val own = ownPosition()
        val stations = if (own == null) CarMapState.stations.sortedByDescending { it.time }
            else CarMapState.stations.sortedBy { CarMapState.distance(own, it.point) }
        val items = ItemList.Builder()
        val error = CarMapState.error ?: mapError
        val title = when {
            error != null -> "APRS map unavailable"
            own == null -> "APRS - waiting for GPS"
            else -> "Nearby APRS stations"
        }
        val limit = carContext.getCarService(ConstraintManager::class.java)
            .getContentLimit(ConstraintManager.CONTENT_LIMIT_TYPE_LIST).coerceAtLeast(1)
        if (error != null) {
            items.addItem(Row.Builder().setTitle("Map status").addText(error).build())
        }
        for (station in stations.take((limit - if (error == null) 0 else 1).coerceAtMost(8))) {
            items.addItem(Row.Builder()
                .setTitle(station.callsign)
                .addText(description(station, own))
                .setBrowsable(true)
                .setOnClickListener { screenManager.push(AprsMapScreen(carContext, station.callsign)) }
                .build())
        }
        if (stations.isEmpty() && error == null) {
            items.setNoItemsMessage("No position reports in the last 24 hours. Enable APRS-IS or connect a radio.")
        }
        return ListTemplate.Builder().setTitle(title).setHeaderAction(Action.APP_ICON)
            .setSingleList(items.build()).build()
    }

    private fun stationTemplate(): Template {
        val station = station()
        val pane = Pane.Builder()
        if (station == null) {
            pane.addRow(Row.Builder().setTitle("Station no longer available")
                .addText("Its reports expired, were cleared, or are hidden by the internet filter.").build())
        } else {
            pane.addRow(Row.Builder().setTitle(description(station, ownPosition()))
                .addText(station.comment.take(160).ifBlank { "APRS position report" }).build())
            val error = CarMapState.error ?: mapError
            if (error != null) pane.addRow(Row.Builder().setTitle("Map status").addText(error).build())
            pane.addAction(Action.Builder().setTitle("Navigate").setOnClickListener {
                // Resolve again: never hand off a position removed since the template was shown.
                val current = station()
                if (current == null) {
                    invalidate()
                    CarToast.makeText(carContext, "Station no longer available", CarToast.LENGTH_LONG).show()
                } else {
                    val uri = String.format(Locale.US, "geo:%.7f,%.7f",
                        current.point.latitude, current.point.longitude)
                    try {
                        carContext.startCarApp(Intent(CarContext.ACTION_NAVIGATE, Uri.parse(uri)))
                    } catch (error: android.content.ActivityNotFoundException) {
                        Log.w("CarMap", "No car navigation app", error)
                        CarToast.makeText(carContext, "No compatible navigation app installed.", CarToast.LENGTH_LONG).show()
                    }
                }
            }.build())
        }
        return PaneTemplate.Builder(pane.build()).setTitle(callsign.orEmpty())
            .setHeaderAction(Action.BACK).build()
    }

    private fun description(station: CarMapState.Station, own: CarMapState.Point?): String {
        val minutes = ((System.currentTimeMillis() - station.time) / 60000).coerceAtLeast(0)
        val age = if (minutes < 1) "Just heard" else if (minutes < 60) "Heard ${minutes}m ago"
            else "Heard ${minutes / 60}h ago"
        val distance = own?.let {
            String.format(Locale.getDefault(), " - %.1f km", CarMapState.distance(it, station.point) / 1000)
        }.orEmpty()
        return "$age$distance - ${if (station.internet) "APRS-IS" else "Radio"}"
    }

    private fun zoomAction(zoomIn: Boolean): Action {
        val bitmap = Bitmap.createBitmap(48, 48, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.BLACK; strokeWidth = 5f }
        canvas.drawLine(10f, 24f, 38f, 24f, paint)
        if (zoomIn) canvas.drawLine(24f, 10f, 24f, 38f, paint)
        return Action.Builder()
            .setTitle(if (zoomIn) "Zoom in" else "Zoom out")
            .setIcon(CarIcon.Builder(IconCompat.createWithBitmap(bitmap)).build())
            .setOnClickListener {
                renderer?.zoom(if (zoomIn) 1 else -1)?.let { zoom = it }
            }
            .build()
    }
}
