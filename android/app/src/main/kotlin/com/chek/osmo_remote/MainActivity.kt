package com.chek.osmo_remote

import io.flutter.embedding.android.FlutterActivity

/** Borrows the process-wide engine from [MainApplication] and leaves it running when closed. */
class MainActivity : FlutterActivity() {
    override fun getCachedEngineId(): String = MainApplication.ENGINE_ID

    override fun shouldDestroyEngineWithHost(): Boolean = false
}
