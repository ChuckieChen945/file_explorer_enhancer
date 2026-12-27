#Requires AutoHotkey v2.0

class MonitorHelper {
    static GetLeftmostIndex() {
        count := MonitorGetCount()
        leftmostIndex := 1
        leftmostX := 0x7FFFFFFF
        loop count {
            MonitorGet(A_Index, &left, &top, &right, &bottom)
            if left < leftmostX {
                leftmostX := left
                leftmostIndex := A_Index
            }
        }
        return leftmostIndex
    }

    static GetRect(monitorIndex := 0) {
        count := MonitorGetCount()
        if monitorIndex < 1 || monitorIndex > count
            monitorIndex := this.GetLeftmostIndex()

        MonitorGet(monitorIndex, &left, &top, &right, &bottom)
        return { Index: monitorIndex, L: left, T: top, R: right, B: bottom, W: right - left, H: bottom - top }
    }

    static GetMonitorAt(x, y) {
        loop MonitorGetCount() {
            MonitorGet(A_Index, &left, &top, &right, &bottom)
            if x >= left && x < right && y >= top && y < bottom
                return A_Index
        }
        return 1
    }
}
