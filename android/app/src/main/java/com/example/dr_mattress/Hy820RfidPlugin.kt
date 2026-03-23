package com.example.dr_mattress

import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class Hy820RfidPlugin : FlutterPlugin, EventChannel.StreamHandler, MethodChannel.MethodCallHandler {
    private lateinit var context: Context
    private var readerManager: HY820ReaderManager? = null
    private var eventSink: EventChannel.EventSink? = null
    private lateinit var methodChannel: MethodChannel

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext

        // Set up EventChannel for tag updates
        EventChannel(binding.binaryMessenger, "hy820_rfid/event").setStreamHandler(this)

        // Set up MethodChannel for control commands
        methodChannel = MethodChannel(binding.binaryMessenger, "hy820_rfid/control")
        methodChannel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        readerManager?.stopAndDisconnect()
    }

    // EventChannel handlers
    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        readerManager = HY820ReaderManager(context, object : HY820ReaderManager.TagCallback {
            override fun onTagRead(epc: String) {
                eventSink?.success(epc)
            }

            override fun onError(errorMsg: String) {
                eventSink?.error("ERROR", errorMsg, null)
            }
        })
    }

    override fun onCancel(arguments: Any?) {
        readerManager?.stopAndDisconnect()
        eventSink = null
    }

    // MethodChannel handlers
    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "startReader" -> {
                readerManager?.connectAndStart()
                result.success("started")
            }
            "stopReader" -> {
                readerManager?.stopAndDisconnect()
                result.success("stopped")
            }
            else -> result.notImplemented()
        }
    }
}
