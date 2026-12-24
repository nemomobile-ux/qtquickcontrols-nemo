import QtQuick
import QtTest

import Nemo.Controls

// A double tap (touch) or a double click (mouse) in the text selects the word under the finger
TestCase {
    id: testCase
    name: "TextSelection"
    when: windowShown

    Component {
        id: windowComponent
        ApplicationWindow {
            property alias field: field
            property alias area: area

            width: 400
            height: 800
            visible: true
            initialPage: Page {
                TextField {
                    id: field
                    y: 100
                    width: parent.width
                    text: "alpha beta gamma"
                }
                TextArea {
                    id: area
                    y: 300
                    width: parent.width
                    text: "alpha beta gamma"
                }
            }
        }
    }

    function createWindow() {
        const window = createTemporaryObject(windowComponent, testCase)
        verify(!!window, "Object exists")
        waitForRendering(window.contentItem)
        return window
    }

    // The middle of the word "beta" in the item's coordinates
    function wordPoint(item) {
        const first = item.positionToRectangle(6)
        const last = item.positionToRectangle(10)
        return Qt.point((first.x + last.x) / 2, first.y + first.height / 2)
    }

    function tap(item, x, y) {
        const sequence = touchEvent(item)
        sequence.press(0, item, x, y).commit()
        sequence.release(0, item, x, y).commit()
    }

    function test_doubleTap_data() {
        return [
            {tag: "TextField, touch", item: "field", touch: true},
            {tag: "TextField, mouse", item: "field", touch: false},
            {tag: "TextArea, touch", item: "area", touch: true},
            {tag: "TextArea, mouse", item: "area", touch: false}
        ]
    }

    function test_doubleTap(data) {
        const window = createWindow()
        const item = window[data.item]
        const point = wordPoint(item)
        if (data.touch) {
            tap(item, point.x, point.y)
            wait(50)
            tap(item, point.x, point.y)
        } else {
            mouseDoubleClickSequence(item, point.x, point.y)
        }
        tryCompare(item, "selectedText", "beta")
        verify(item.activeFocus)
    }

    // One tap only moves the cursor
    function test_singleTap_data() {
        return [
            {tag: "TextField", item: "field"},
            {tag: "TextArea", item: "area"}
        ]
    }

    function test_singleTap(data) {
        const window = createWindow()
        const item = window[data.item]
        const point = wordPoint(item)
        tap(item, point.x, point.y)
        tryCompare(item, "activeFocus", true)
        wait(Qt.styleHints.mouseDoubleClickInterval + 50)
        compare(item.selectedText, "")
        compare(item.cursorPosition, item.positionAt(point.x, point.y))
    }

    // The selection handles of TextField show after a double tap
    function test_doubleTapShowsHandles() {
        const window = createWindow()
        const item = window.field
        const point = wordPoint(item)
        tap(item, point.x, point.y)
        wait(50)
        tap(item, point.x, point.y)
        tryCompare(item, "selectedText", "beta")
        const handles = []
        for (let i = 0; i < item.children.length; i++) {
            const child = item.children[i]
            if (child.radius !== undefined && child.z === 10) {
                handles.push(child)
            }
        }
        compare(handles.length, 2)
        verify(handles[0].visible)
        verify(handles[1].visible)
    }

    function editMenu(item) {
        for (let i = 0; i < item.data.length; i++) {
            const child = item.data[i]
            if (child.popup !== undefined && child.opened !== undefined) {
                return child
            }
        }
        return null
    }

    // A double click selects the word and leaves the edit menu closed, so the text field keeps the focus
    function test_doubleClickKeepsMenuClosed() {
        const window = createWindow()
        const item = window.field
        const point = wordPoint(item)
        const menu = editMenu(item)
        verify(!!menu, "Edit menu exists")
        mouseDoubleClickSequence(item, point.x, point.y)
        tryCompare(item, "selectedText", "beta")
        wait(50)
        compare(menu.opened, false)
        verify(item.activeFocus)
    }

    // A long press still selects the word
    function test_longPress() {
        const window = createWindow()
        const item = window.field
        const point = wordPoint(item)
        const sequence = touchEvent(item)
        sequence.press(0, item, point.x, point.y).commit()
        wait(Qt.styleHints.mousePressAndHoldInterval + 200)
        sequence.release(0, item, point.x, point.y).commit()
        tryCompare(item, "selectedText", "beta")
        verify(item.activeFocus)
    }
}
