package com.alicaners.lean_assistant

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createAndonChannel()
    }

    /**
     * The channel downtime notifications arrive on (AndroidManifest:
     * default_notification_channel_id). High importance: sound and a banner
     * at the top of the screen, as a stopped machine cannot wait.
     * Creating it again on every start is harmless: Android keeps what the
     * user changed in the settings.
     */
    private fun createAndonChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return

        val channel = NotificationChannel(
            ANDON_CHANNEL_ID,
            getString(R.string.andon_channel_name),
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = getString(R.string.andon_channel_description)
        }
        getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
    }

    companion object {
        const val ANDON_CHANNEL_ID = "andon"
    }
}