package com.example.dr_mattress

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import com.port.Adapt
import com.pda.rfid.EPCModel
import com.pda.rfid.IAsynchronousMessage
import com.pda.rfid.uhf.UHFReader

/**
 * Handles low-level connection to the HY820 RFID reader using Hopeland SDK.
 */
class HY820ReaderManager(
    private val context: Context,
    private val callback: TagCallback
) {

    interface TagCallback {
        fun onTagRead(epc: String)
        fun onError(errorMsg: String)
    }

    private val TAG = "HY820ReaderManager"
    private val mainHandler = Handler(Looper.getMainLooper())
    private var isOpened = false
    private var isInventorying = false

    fun connectAndStart() {
        if (isInventorying) {
            Log.d(TAG, "Already inventorying; ignoring connectAndStart()")
            return
        }

        try {
            Log.d(TAG, "Initializing Adapt.init()")
            val initRes = Adapt.init(context)
            Log.d(TAG, "Adapt.init returned: $initRes")

            if (!isOpened) {
                Log.d(TAG, "Opening UHFReader connection...")

                val asyncCallback = object : IAsynchronousMessage {
                    override fun OutPutEPC(epcModel: EPCModel) {
                        val epcStr = epcModel._EPC ?: ""
                        Log.d(TAG, "Tag detected: EPC=$epcStr")
                        mainHandler.post { callback.onTagRead(epcStr) }
                    }
                }

                isOpened = UHFReader.getUHFInstance().OpenConnect(asyncCallback)
                Log.d(TAG, "OpenConnect() result: $isOpened")

                if (!isOpened) {
                    val msg = "Failed to open UHFReader connection"
                    Log.e(TAG, msg)
                    mainHandler.post { callback.onError(msg) }
                    return
                }

                try {
                    UHFReader._Config.SetEPCBaseBandParam(255, 4, 0, 2)
                    UHFReader._Config.SetANTPowerParam(1, 30)
                    UHFReader._Config.SetTagUpdateParam(2, 0)
                    Log.d(TAG, "UHFReader configuration complete")
                } catch (e: Exception) {
                    Log.w(TAG, "Configuration exception: ${e.message}")
                }
            }

            Log.d(TAG, "Starting continuous inventory...")
            val res = UHFReader._Tag6C.GetEPC_TID(1, 1)
            if (res != 0) Log.w(TAG, "GetEPC_TID returned: $res")
            else Log.d(TAG, "Inventory started successfully")

            isInventorying = true

        } catch (e: Exception) {
            Log.e(TAG, "Exception in connectAndStart: ${e.message}")
            mainHandler.post { callback.onError("Exception in connectAndStart: ${e.message}") }
        }
    }

    fun stopAndDisconnect() {
        if (!isInventorying) {
            Log.d(TAG, "Not inventorying; ignoring stopAndDisconnect()")
            return
        }

        try {
            Log.d(TAG, "Stopping inventory...")
            UHFReader.getUHFInstance().Stop()
            isInventorying = false
        } catch (e: Exception) {
            Log.e(TAG, "Exception in stopAndDisconnect: ${e.message}")
            mainHandler.post { callback.onError("Exception in stopAndDisconnect: ${e.message}") }
        }
    }
}
