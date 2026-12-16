package dev.swiftcrossui.androidbackend

import android.app.Activity
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout

class HitTestabilityControlContainer(
    activity: Activity,
    child: View,
    var isHitTestabilityEnabled: Boolean,
) : FrameLayout(activity) {
    init {
        child.layoutParams =
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
                Gravity.FILL,
            )

        addView(child)
    }

    // Return true to steal motion events from the children.
    override fun onInterceptTouchEvent(ev: MotionEvent) =
        !isHitTestabilityEnabled || super.onInterceptTouchEvent(ev)
}
