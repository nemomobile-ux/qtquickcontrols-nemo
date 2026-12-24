import QtQuick
import QtTest

import Nemo
import Nemo.Controls

// The bar is filled up to its value: the filled part (the items in the accent color) ends at value * width
TestCase {
    id: testCase
    name: "ProgressBarFill"
    when: windowShown
    width: 400
    height: 100

    Window {
        id: window
        width: 400
        height: 100
        visible: true

        ProgressBar {
            id: bar
            width: 400
        }
    }

    // A bar made with its value, as a notification makes it
    Component {
        id: barComponent
        ProgressBar {
            width: 400
        }
    }

    // The right edge, in bar coordinates, of the visible items of the content in the accent color
    function filledEnd(item, bar) {
        let end = 0
        const accent = item.color !== undefined && Qt.colorEqual(item.color, Theme.accentColor)
        if (item.visible && item.width > 0 && accent) {
            end = item.mapToItem(bar, item.width, 0).x
        }
        for (let i = 0; i < item.children.length; i++) {
            end = Math.max(end, filledEnd(item.children[i], bar))
        }
        return end
    }

    function test_fill_data() {
        return [
            {tag: "0", value: 0},
            {tag: "0.4", value: 0.4},
            {tag: "1", value: 1}
        ]
    }

    function test_fill(data) {
        const created = createTemporaryObject(barComponent, window.contentItem, {value: data.value})
        verify(!!created, "Object exists")
        fuzzyCompare(filledEnd(created.contentItem, created),
                     created.leftPadding + created.availableWidth * data.value, 1)
    }

    // The filled part follows a new value
    function test_valueChange() {
        bar.value = 0.25
        fuzzyCompare(filledEnd(bar.contentItem, bar), bar.leftPadding + bar.availableWidth * 0.25, 1)
        bar.value = 0.75
        fuzzyCompare(filledEnd(bar.contentItem, bar), bar.leftPadding + bar.availableWidth * 0.75, 1)
    }

    // An indeterminate bar shows its stripes over the whole width (they reach past it, clipped)
    function test_indeterminate() {
        bar.value = 0
        bar.indeterminate = true
        verify(filledEnd(bar.contentItem, bar) >= bar.leftPadding + bar.availableWidth - 1)
        bar.indeterminate = false
    }
}
