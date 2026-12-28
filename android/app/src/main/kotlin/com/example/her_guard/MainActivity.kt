
package com.example.her_guard

import android.Manifest
import android.content.pm.PackageManager
import android.telephony.SmsManager
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val channelName = "com.example.her_guard/sms"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        ).setMethodCallHandler { call, result ->

            when (call.method) {

                "sendSms" -> {
                    val phone = call.argument<String>("phone")
                    val message = call.argument<String>("message")

                    if (phone.isNullOrBlank() || message.isNullOrBlank()) {
                        result.error(
                            "INVALID_ARGUMENT",
                            "Phone number and message are required.",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    if (
                        ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.SEND_SMS
                        ) != PackageManager.PERMISSION_GRANTED
                    ) {
                        result.error(
                            "PERMISSION_DENIED",
                            "SMS permission has not been granted.",
                            null
                        )
                        return@setMethodCallHandler
                    }

                    try {
                        @Suppress("DEPRECATION")
                        val smsManager = SmsManager.getDefault()

                        val parts = smsManager.divideMessage(message)

                        if (parts.size > 1) {
                            smsManager.sendMultipartTextMessage(
                                phone,
                                null,
                                parts,
                                null,
                                null
                            )
                        } else {
                            smsManager.sendTextMessage(
                                phone,
                                null,
                                message,
                                null,
                                null
                            )
                        }

                        result.success(true)

                    } catch (e: Exception) {
                        result.error(
                            "SMS_FAILED",
                            e.message ?: "Unable to submit SMS.",
                            null
                        )
                    }
                }

                else -> result.notImplemented()
            }
        }
    }
}
