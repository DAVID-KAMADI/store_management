package com.example.dr_mattress

import android.Manifest
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.VibrationEffect
import android.os.Vibrator
import android.util.Log
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private var readerManager: HY820ReaderManager? = null
    private var eventSink: EventChannel.EventSink? = null
    private var flutterMethodChannel: MethodChannel? = null

    private val EVENT_CHANNEL = "hy820_rfid/event"
    private val METHOD_CHANNEL = "hy820_rfid/control"
    private val REQ_READ_PHONE_STATE = 1001
    private val TAG = "MainActivity"

    private val seenTags = mutableSetOf<String>()

    // Receiver for hardware trigger key (optional)
    private val scanKeyReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            when (intent?.action) {
                "com.eastaeon.rfidkey.KEY_DOWN" -> flutterMethodChannel?.invokeMethod("startReader", null)
                "com.eastaeon.rfidkey.KEY_UP" -> flutterMethodChannel?.invokeMethod("stopReader", null)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        Log.d(TAG, "Configuring Flutter engine...")

        flutterMethodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
        flutterMethodChannel!!.setMethodCallHandler { call, result ->
            when (call.method) {
                "startReader" -> {
                    Log.d(TAG, "Received startReader from Flutter")
                    seenTags.clear()
                    startReader()
                    result.success(null)
                }
                "stopReader" -> {
                    Log.d(TAG, "Received stopReader from Flutter")
                    stopReader()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    Log.d(TAG, "EventChannel listener attached")
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    Log.d(TAG, "EventChannel listener cancelled")
                    eventSink = null
                }
            })
    }

    override fun onStart() {
        super.onStart()
        val filter = IntentFilter().apply {
            addAction("com.eastaeon.rfidkey.KEY_DOWN")
            addAction("com.eastaeon.rfidkey.KEY_UP")
        }
        registerReceiver(scanKeyReceiver, filter)
    }

    override fun onStop() {
        super.onStop()
        unregisterReceiver(scanKeyReceiver)
    }

    // -----------------------------------------------------------
    // 🔹 Scanner Control
    private fun startReader() {
        Log.d(TAG, "startReader() called")

        if (ActivityCompat.checkSelfPermission(this, Manifest.permission.READ_PHONE_STATE)
            != PackageManager.PERMISSION_GRANTED
        ) {
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.READ_PHONE_STATE),
                REQ_READ_PHONE_STATE
            )
            return
        }

        if (readerManager == null) {
            Log.d(TAG, "Creating HY820ReaderManager instance")
            readerManager = HY820ReaderManager(this, object : HY820ReaderManager.TagCallback {
                override fun onTagRead(epc: String) {
                    val isNewTag = seenTags.add(epc)
                    if (isNewTag) {
                        playBeep()
                        vibrateDevice()
                    }
                    Log.d(TAG, "Tag read: $epc")
                    eventSink?.success(epc)
                }

                override fun onError(errorMsg: String) {
                    Log.e(TAG, "Reader error: $errorMsg")
                    eventSink?.error("ERROR", errorMsg, null)
                }
            })
        }

        readerManager?.connectAndStart()
    }

    private fun stopReader() {
        Log.d(TAG, "stopReader() called")
        readerManager?.stopAndDisconnect()
        readerManager = null
    }

    // -----------------------------------------------------------
    // 🔹 Feedback Helpers
    private fun playBeep() {
        try {
            val toneGen = ToneGenerator(AudioManager.STREAM_MUSIC, 100)
            toneGen.startTone(ToneGenerator.TONE_PROP_BEEP, 150)
        } catch (e: Exception) {
            Log.e(TAG, "Beep failed: ${e.message}")
        }
    }

    private fun vibrateDevice() {
        try {
            val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            if (vibrator.hasVibrator()) {
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                    vibrator.vibrate(VibrationEffect.createOneShot(100, VibrationEffect.DEFAULT_AMPLITUDE))
                } else {
                    @Suppress("DEPRECATION")
                    vibrator.vibrate(100)
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Vibration failed: ${e.message}")
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_READ_PHONE_STATE) {
            if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
                startReader()
            } else {
                eventSink?.error("PERMISSION_DENIED", "READ_PHONE_STATE denied", null)
            }
        }
    }
}
