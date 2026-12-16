package com.example.myapplication

import androidx.compose.runtime.Composable
import androidx.compose.runtime.snapshots.SnapshotStateList
import androidx.compose.ui.graphics.Color
import androidx.navigation.NavController

/**
 * OpenRouter integration point.
 * Live requests are intentionally disabled until a secure backend route is configured.
 * No provider credential is stored in the Android application.
 */
suspend fun getOpenRouterResponse(history: List<MessageData>): String {
    return "OpenRouter is ready to be connected. Live responses will be enabled when its secure API connection is configured."
}

@Composable
fun GrokNav(
    navController: NavController,
    searchWord: String = "",
    onSearchWordChange: (String) -> Unit = {},
    isGlobalSearch: Boolean = false,
    onGlobalSubmit: (String) -> Unit = {},
    externalMessages: SnapshotStateList<MessageData>? = null,
    externalIsLoading: Boolean = false
) {
    ChatStructure(
        nav = Color(0xFF7657D6),
        platformName = "OpenRouter",
        searchWord = searchWord,
        onSearchWordChange = onSearchWordChange,
        isGlobalSearch = isGlobalSearch,
        onGlobalSubmit = onGlobalSubmit,
        externalMessages = externalMessages,
        externalIsLoading = externalIsLoading
    )
}
