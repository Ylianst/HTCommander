package com.meshcentral.htcommander

import android.content.pm.ApplicationInfo
import androidx.car.app.CarAppService
import androidx.car.app.Session
import androidx.car.app.validation.HostValidator

/**
 * Entry point for the Android Auto car UI.
 *
 * Declared in AndroidManifest.xml with the `androidx.car.app.CarAppService`
 * intent filter and the POI + IOT categories. The host
 * (Android Auto / the Desktop Head Unit) binds to this service and drives the
 * screens returned by [RadioSession].
 */
class RadioCarAppService : CarAppService() {
    override fun createHostValidator(): HostValidator {
        if (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0) {
            return HostValidator.ALLOW_ALL_HOSTS_VALIDATOR
        }
        return HostValidator.Builder(this)
            .addAllowedHosts(androidx.car.app.R.array.hosts_allowlist_sample)
            .build()
    }

    override fun onCreateSession(): Session = RadioSession()
}
