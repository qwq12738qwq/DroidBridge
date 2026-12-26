@file:Suppress("DEPRECATION")

package com.droidbridge.secondscreen

import android.graphics.Bitmap
import android.media.Image

/** The [width] leftmost columns of an RGBA_8888 image, or null when its memory is laid out otherwise. */
fun Image.rgbaBitmap(width: Int): Bitmap? {
    val plane = planes.singleOrNull() ?: return null
    if (plane.pixelStride != 4 || plane.rowStride % 4 != 0 || plane.rowStride < width * 4) return null
    val source = plane.buffer.duplicate()
    if (source.remaining().toLong() < plane.rowStride.toLong() * height) return null
    val padded = Bitmap.createBitmap(plane.rowStride / 4, height, Bitmap.Config.ARGB_8888)
    padded.copyPixelsFromBuffer(source)
    return if (padded.width == width) padded else Bitmap.createBitmap(padded, 0, 0, width, height)
}
