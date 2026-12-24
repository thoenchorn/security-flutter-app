package com.example.flutter_security_app

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Block screenshots and screen recording from the very first frame,
        // before the Flutter engine and plugins are initialized.
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
}
