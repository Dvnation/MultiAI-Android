package com.example.myapplication

/**
 * Cerebras integration point.
 * Live requests are intentionally disabled until the secure backend route is configured.
 * No provider credentials are stored in the Android client.
 */
suspend fun getCerebrasResponse(history: List<MessageData>): String {
    return "Cerebras is ready to be connected. Live responses will be enabled when its secure API connection is configured."
}
