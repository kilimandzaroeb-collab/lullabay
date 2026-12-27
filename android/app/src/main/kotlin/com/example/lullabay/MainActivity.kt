package com.example.lullabay

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.speech.RecognizerIntent
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    private var pendingVoiceRecognitionResult: MethodChannel.Result? = null

    override fun onResume() {
        super.onResume()
        CareFeedingWidgetProvider.refresh(applicationContext)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CARE_WIDGET_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "refresh" -> {
                    CareFeedingWidgetProvider.refresh(applicationContext)
                    result.success(null)
                }
                "requestPinWidget" -> {
                    result.success(CareFeedingWidgetProvider.requestPin(applicationContext))
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            VOICE_CAPTURE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "recognizeFeeding" -> launchVoiceRecognition(result)
                else -> result.notImplemented()
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun launchVoiceRecognition(result: MethodChannel.Result) {
        if (pendingVoiceRecognitionResult != null) {
            result.error("BUSY", "A speech-recognition request is already active.", null)
            return
        }

        val speechIntent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(
                RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                RecognizerIntent.LANGUAGE_MODEL_FREE_FORM,
            )
            putExtra(RecognizerIntent.EXTRA_LANGUAGE, "pl-PL")
            putExtra(
                RecognizerIntent.EXTRA_PROMPT,
                "Powiedz: zapisz karmienie albo dodaj karmienie",
            )
            putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
        }

        try {
            pendingVoiceRecognitionResult = result
            startActivityForResult(speechIntent, VOICE_RECOGNITION_REQUEST_CODE)
        } catch (_: ActivityNotFoundException) {
            pendingVoiceRecognitionResult = null
            result.error(
                "VOICE_RECOGNIZER_UNAVAILABLE",
                "No Android speech-recognition activity is available.",
                null,
            )
        } catch (_: Exception) {
            pendingVoiceRecognitionResult = null
            result.error(
                "VOICE_RECOGNITION_FAILED",
                "Android speech recognition could not be started.",
                null,
            )
        }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != VOICE_RECOGNITION_REQUEST_CODE) return

        val pendingResult = pendingVoiceRecognitionResult ?: return
        pendingVoiceRecognitionResult = null
        if (resultCode != Activity.RESULT_OK) {
            pendingResult.success(null)
        } else {
            val matches = data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
            pendingResult.success(matches ?: emptyList<String>())
        }
    }

    override fun onDestroy() {
        pendingVoiceRecognitionResult?.error(
            "VOICE_ACTIVITY_DESTROYED",
            "The activity was closed before speech recognition finished.",
            null,
        )
        pendingVoiceRecognitionResult = null
        super.onDestroy()
    }

    private companion object {
        const val CARE_WIDGET_CHANNEL = "lullabay/care_widget"
        const val VOICE_CAPTURE_CHANNEL = "lullabay/voice_capture"
        const val VOICE_RECOGNITION_REQUEST_CODE = 0xCA4E
    }
}
