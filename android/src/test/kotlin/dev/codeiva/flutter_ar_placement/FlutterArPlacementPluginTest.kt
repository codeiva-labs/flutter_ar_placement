package dev.codeiva.flutter_ar_placement

import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

internal class FlutterArPlacementPluginTest {
    @Test
    fun isSupported_returnsFalseWhenArCoreIsUnavailable() {
        val plugin = FlutterArPlacementPlugin()
        var value: Any? = null
        var completed = false
        val result = object : MethodChannel.Result {
            override fun success(result: Any?) {
                value = result
                completed = true
            }

            override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                throw AssertionError("unexpected error: $errorCode $errorMessage")
            }

            override fun notImplemented() {
                throw AssertionError("expected isSupported to be implemented")
            }
        }

        plugin.onMethodCall(MethodCall("isSupported", null), result)

        assertTrue(completed)
        assertEquals(false, value)
    }

    @Test
    fun channelConstantsAreStable() {
        assertEquals("dev.codeiva/flutter_ar_placement", FlutterArPlacementPlugin.CHANNEL)
        assertEquals(
            "dev.codeiva/flutter_ar_placement_view",
            FlutterArPlacementPlugin.VIEW_TYPE,
        )
    }
}
