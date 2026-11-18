package com.example.mobile_hearing_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var ambientMicrophone: AmbientMicrophone? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ambientMicrophone = AmbientMicrophone(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        ambientMicrophone?.dispose()
        ambientMicrophone = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
