package org.verya.routeledger

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class NotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when(intent.action) {
        "org.verya.routeledger.ACTION_REJECT" -> {
            TestBridge.nativeOnNotificationAction("reject")
        }
        "org.verya.routeledger.ACTION_ANSWER" -> {
            TestBridge.nativeOnNotificationAction("answer")
        }
    }
    }
}
