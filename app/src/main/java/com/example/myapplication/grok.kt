package com.example.myapplication

import androidx.compose.runtime.Composable
import androidx.compose.runtime.snapshots.SnapshotStateList
import androidx.compose.ui.graphics.Color
import androidx.navigation.NavController

/** OpenRouter requests are securely proxied through the MultiAI backend. */
suspend fun getOpenRouterResponse(history: List<MessageData>): String =
    requestBackendAiResponse("OpenRouter", history)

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
