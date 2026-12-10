// SPDX-License-Identifier: GPL-3.0-or-later
package dev.cadra.gt6;

import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.Path;

/** The same open hexagon as the launcher icon. */
final class BootAnimation {
    static final float WIDTH = 48, TOP = -24, BOTTOM = 24, INTRO = 0.6f;
    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Path mark = new Path();

    BootAnimation() {
        paint.setColor(0xff82e4d1);
        mark.moveTo(22, -13);
        mark.lineTo(0, -24);
        mark.lineTo(-22, -12);
        mark.lineTo(-22, 12);
        mark.lineTo(0, 24);
        mark.lineTo(22, 13);
        mark.lineTo(14, 8);
        mark.lineTo(0, 15);
        mark.lineTo(-14, 8);
        mark.lineTo(-14, -8);
        mark.lineTo(0, -15);
        mark.lineTo(14, -8);
        mark.close();
    }

    void draw(Canvas canvas, float cx, float cy, float unit, float time) {
        canvas.save();
        canvas.translate(cx, cy);
        canvas.scale(unit, unit);
        canvas.drawPath(mark, paint);
        canvas.restore();
    }
}
