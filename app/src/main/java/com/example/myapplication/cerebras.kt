package com.example.myapplication

/** Cerebras requests are securely proxied through the MultiAI backend. */
suspend fun getCerebrasResponse(history: List<MessageData>): String =
    requestBackendAiResponse("Cerebras", history)
