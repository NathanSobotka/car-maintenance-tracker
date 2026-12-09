package com.nathansobotka.car_vitals

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.segmentation.subject.SubjectSegmentation
import com.google.mlkit.vision.segmentation.subject.SubjectSegmenterOptions
import java.io.File
import java.io.FileOutputStream

/**
 * Car photo work that runs on the phone: background cutout (ML Kit subject
 * segmentation), a check for a ready made see through PNG, and trimming and
 * shrinking. Nothing here sends a photo anywhere.
 */
object CarPhoto {
    /** The longest side the cutout works at. Bigger photos are shrunk first. */
    const val CUTOUT_MAX_SIDE = 1600

    /** A PNG counts as already cut out when this share of its pixels is see through. */
    const val CUTOUT_MIN_TRANSPARENT = 0.10

    /** Shrinks to the longest side while decoding, so a big photo never loads whole. */
    fun decode(path: String, maxSide: Int): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
        var sample = 1
        while (maxOf(bounds.outWidth, bounds.outHeight) / (sample * 2) >= maxSide) sample *= 2
        val opts = BitmapFactory.Options().apply {
            inSampleSize = sample
            inPreferredConfig = Bitmap.Config.ARGB_8888
        }
        val bmp = BitmapFactory.decodeFile(path, opts) ?: return null
        val longest = maxOf(bmp.width, bmp.height)
        if (longest <= maxSide) return bmp
        val scale = maxSide.toFloat() / longest
        return Bitmap.createScaledBitmap(bmp, (bmp.width * scale).toInt(), (bmp.height * scale).toInt(), true)
            .also { if (it !== bmp) bmp.recycle() }
    }

    /** Share of pixels that are mostly see through, from a coarse sample. 0 when there is no alpha. */
    fun transparentShare(path: String): Double {
        val bmp = decode(path, 200) ?: return 0.0
        if (!bmp.hasAlpha()) return 0.0
        var clear = 0
        var total = 0
        for (y in 0 until bmp.height) for (x in 0 until bmp.width) {
            total++
            if (Color.alpha(bmp.getPixel(x, y)) < 128) clear++
        }
        bmp.recycle()
        return if (total == 0) 0.0 else clear.toDouble() / total
    }

    /**
     * Removes the background. Calls back with null on success or an error text
     * a person can act on. The model downloads once through Google Play
     * services, so the first run needs internet.
     */
    fun cutout(context: Context, input: String, output: String, done: (String?) -> Unit) {
        val bmp = decode(input, CUTOUT_MAX_SIDE)
        if (bmp == null) {
            done("That photo could not be read.")
            return
        }
        val segmenter = SubjectSegmentation.getClient(
            SubjectSegmenterOptions.Builder().enableForegroundBitmap().build(),
        )
        segmenter.process(InputImage.fromBitmap(bmp, 0))
            .addOnSuccessListener { result ->
                val fg = result.foregroundBitmap
                if (fg == null) {
                    done("No car found in that photo.")
                } else {
                    try {
                        savePng(trim(fg), output)
                        done(null)
                    } catch (e: Exception) {
                        done("The cutout could not be saved: ${e.message}")
                    }
                }
                segmenter.close()
                bmp.recycle()
            }
            .addOnFailureListener { e ->
                segmenter.close()
                bmp.recycle()
                done(
                    "The cutout model is not ready. Connect to the internet and try again " +
                        "(Google downloads it once). ${e.message ?: ""}".trim(),
                )
            }
    }

    /** Writes the image trimmed to what is visible and no larger than [maxSide]. */
    fun trimAndShrink(input: String, output: String, maxSide: Int): String? {
        val bmp = decode(input, maxSide * 3) ?: return "That photo could not be read."
        return try {
            val trimmed = if (bmp.hasAlpha()) trim(bmp) else bmp
            val longest = maxOf(trimmed.width, trimmed.height)
            val out = if (longest > maxSide) {
                val s = maxSide.toFloat() / longest
                Bitmap.createScaledBitmap(trimmed, (trimmed.width * s).toInt().coerceAtLeast(1), (trimmed.height * s).toInt().coerceAtLeast(1), true)
            } else trimmed
            savePng(out, output)
            null
        } catch (e: Exception) {
            "The photo could not be saved: ${e.message}"
        }
    }

    /** Crops away the see through border so the car fills its box. */
    fun trim(src: Bitmap): Bitmap {
        val w = src.width
        val h = src.height
        val row = IntArray(w)
        var top = -1
        var bottom = -1
        var left = w
        var right = -1
        for (y in 0 until h) {
            src.getPixels(row, 0, w, 0, y, w, 1)
            var any = false
            for (x in 0 until w) {
                if (Color.alpha(row[x]) > 24) {
                    any = true
                    if (x < left) left = x
                    if (x > right) right = x
                }
            }
            if (any) {
                if (top == -1) top = y
                bottom = y
            }
        }
        if (top == -1) return src
        return Bitmap.createBitmap(src, left, top, right - left + 1, bottom - top + 1)
    }

    private fun savePng(bmp: Bitmap, path: String) {
        val tmp = File("$path.tmp")
        FileOutputStream(tmp).use { bmp.compress(Bitmap.CompressFormat.PNG, 100, it) }
        if (!tmp.renameTo(File(path))) {
            tmp.copyTo(File(path), overwrite = true)
            tmp.delete()
        }
    }
}
