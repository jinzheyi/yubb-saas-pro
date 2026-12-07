package com.shengyu.im.shengyu_ui_admin_im

import android.app.PictureInPictureParams
import android.content.Context
import android.content.res.Configuration
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Rational
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pipChannel: MethodChannel? = null
    private var phoneStateChannel: MethodChannel? = null

    private var isCallActive = false
    private var isVideoCall = false

    private val mainHandler = Handler(Looper.getMainLooper())
    private var lastExternalCallState = "idle"
    private val audioModePollRunnable = object : Runnable {
        override fun run() {
            if (!isCallActive) return
            checkExternalPhoneAudioMode()
            mainHandler.postDelayed(this, 800L)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.shengyu.im/call_screen_awake")
            .setMethodCallHandler { call, result ->
                if (call.method != "setKeepScreenOn") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val enabled = call.arguments as? Boolean ?: false
                if (enabled) {
                    window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                } else {
                    window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                }
                result.success(null)
            }

        pipChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.shengyu.im/call_pip").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "setCallActive" -> {
                        val args = call.arguments as? Map<*, *>
                        val active = args?.get("active") as? Boolean ?: false
                        val video = args?.get("isVideo") as? Boolean ?: false
                        updateCallState(active, video)
                        result.success(null)
                    }
                    "enterPictureInPicture" -> {
                        val args = call.arguments as? Map<*, *>
                        val video = args?.get("isVideo") as? Boolean ?: isVideoCall
                        val entered = enterCallPipMode(video)
                        result.success(entered)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        phoneStateChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.shengyu.im/call_phone_state")
    }

    private fun updateCallState(active: Boolean, video: Boolean) {
        isCallActive = active
        isVideoCall = video
        updateAutoEnterPipParams()
        mainHandler.removeCallbacks(audioModePollRunnable)
        if (active) {
            lastExternalCallState = "idle"
            mainHandler.postDelayed(audioModePollRunnable, 800L)
        } else {
            if (lastExternalCallState != "idle") {
                lastExternalCallState = "idle"
                phoneStateChannel?.invokeMethod("onExternalPhoneCallStateChanged", "idle")
            }
            // 若通话结束时正处于系统桌面画中画（PiP），自动收起/关闭小窗，避免残留缩小版主界面
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && isInPictureInPictureMode) {
                moveTaskToBack(false)
            }
        }
    }

    private fun updateAutoEnterPipParams() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                val builder = PictureInPictureParams.Builder()
                    .setAspectRatio(if (isVideoCall) Rational(9, 16) else Rational(1, 1))
                    .setAutoEnterEnabled(isCallActive)
                setPictureInPictureParams(builder.build())
            } catch (_: Throwable) {
            }
        }
    }

    private fun enterCallPipMode(video: Boolean): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        return try {
            val builder = PictureInPictureParams.Builder()
                .setAspectRatio(if (video) Rational(9, 16) else Rational(1, 1))
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                builder.setAutoEnterEnabled(isCallActive)
            }
            enterPictureInPictureMode(builder.build())
        } catch (_: Throwable) {
            false
        }
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        // Android 8~11 兜底：通话中按 Home 键自动切入桌面系统画中画小窗
        if (isCallActive && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            enterCallPipMode(isVideoCall)
        }
    }

    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: Configuration) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        pipChannel?.invokeMethod("onPipModeChanged", isInPictureInPictureMode)
    }

    private fun checkExternalPhoneAudioMode() {
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        val nextState = when (audioManager.mode) {
            AudioManager.MODE_RINGTONE -> "ringing"
            AudioManager.MODE_IN_CALL -> "offhook"
            else -> "idle"
        }
        if (nextState != lastExternalCallState) {
            lastExternalCallState = nextState
            phoneStateChannel?.invokeMethod("onExternalPhoneCallStateChanged", nextState)
        }
    }

    override fun onDestroy() {
        mainHandler.removeCallbacks(audioModePollRunnable)
        super.onDestroy()
    }
}
