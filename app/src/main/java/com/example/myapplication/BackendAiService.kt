package com.example.myapplication

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.put
import kotlinx.serialization.json.putJsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import java.util.concurrent.TimeUnit

private const val MULTIAI_BACKEND_URL = "https://multisearch-ai-backend.onrender.com"

private val backendAiHttpClient: OkHttpClient by lazy {
    OkHttpClient.Builder()
        .connectTimeout(30, TimeUnit.SECONDS)
        .readTimeout(90, TimeUnit.SECONDS)
        .callTimeout(100, TimeUnit.SECONDS)
        .build()
}

/** Sends chat history to the secure MultiAI backend. Provider credentials stay server-side. */
suspend fun requestBackendAiResponse(platform: String, history: List<MessageData>): String =
    withContext(Dispatchers.IO) {
        try {
            val validHistory = history.filter { it.content.isNotBlank() }.takeLast(12)
            if (validHistory.none { !it.isFromAI }) {
                return@withContext "Please enter a message before contacting $platform."
            }

            val payload = buildJsonObject {
                put("platform", platform)
                putJsonArray("messages") {
                    validHistory.forEach { message ->
                        add(buildJsonObject {
                            put("content", message.content)
                            put("time", message.time)
                            put("isFromAI", message.isFromAI)
                        })
                    }
                }
            }

            val request = Request.Builder()
                .url("$MULTIAI_BACKEND_URL/api/ai/chat")
                .post(payload.toString().toRequestBody("application/json; charset=utf-8".toMediaType()))
                .header("Accept", "application/json")
                .build()

            backendAiHttpClient.newCall(request).execute().use { response ->
                val responseText = response.body?.string().orEmpty()
                if (!response.isSuccessful) {
                    val detail = runCatching {
                        Json.parseToJsonElement(responseText).jsonObject["error"]?.jsonPrimitive?.content
                    }.getOrNull()
                    "$platform is temporarily unavailable (${response.code}). ${detail ?: "Please try again."}"
                } else {
                    val root = Json.parseToJsonElement(responseText).jsonObject
                    val answer = root["response"]?.jsonPrimitive?.content.orEmpty()
                    if (answer.isBlank()) "$platform returned an empty response. Please try again."
                    else cleanResponseText(answer)
                }
            }
        } catch (error: Exception) {
            "$platform connection error: ${error.localizedMessage ?: "Unable to reach the MultiAI server."}"
        }
    }
