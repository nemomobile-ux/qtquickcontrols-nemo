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
            property alias viewer: viewer
            property alias viewerText: viewerText
            property alias note: note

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
                // A short read-only text in a higher area
                TextArea {
                    id: note
                    y: 0
                    width: parent.width
                    height: 90
                    readOnly: true
                    selectByMouse: false
                    text: "alpha beta gamma"
                }
                // A text viewer: a drag scrolls, the text cannot be edited
                Flickable {
                    id: viewer
                    y: 450
                    width: parent.width
                    height: 200
                    contentHeight: viewerText.height
                    clip: true
                    TextArea {
                        id: viewerText
                        width: viewer.width
                        readOnly: true
                        selectByMouse: false
                        text: "alpha beta gamma" + "\nline".repeat(40)
                    }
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

    // The loader of the edit menu; the menu itself exists only after it opened once
    function editMenuLoader(item) {
        for (let i = 0; i < item.data.length; i++) {
            const child = item.data[i]
            if (child.sourceComponent !== undefined) {
                return child
            }
        }
        return null
    }

    function menuOpened(item) {
        const loader = editMenuLoader(item)
        return loader !== null && loader.item !== null && loader.item.opened
    }

    // A double click selects the word and leaves the edit menu closed, so the text field keeps the focus
    function test_doubleClickKeepsMenuClosed() {
        const window = createWindow()
        const item = window.field
        const point = wordPoint(item)
        verify(!!editMenuLoader(item), "Edit menu loader exists")
        mouseDoubleClickSequence(item, point.x, point.y)
        tryCompare(item, "selectedText", "beta")
        wait(50)
        verify(!menuOpened(item))
        verify(item.activeFocus)
    }

    // The whole text selected and the field focused; "beta" in the middle is far from the selection handles
    function selectAllText(item) {
        item.forceActiveFocus()
        item.selectAll()
        compare(item.selectedText, "alpha beta gamma")
    }

    function selectionHandles(item) {
        const handles = []
        for (let i = 0; i < item.children.length; i++) {
            const child = item.children[i]
            if (child.radius !== undefined && child.z === 10) {
                handles.push(child)
            }
        }
        return handles
    }

    // A click (mouse) or a tap (touch) on the selection opens the edit menu and keeps the selection
    function test_tapOnSelectionOpensMenu_data() {
        return [
            {tag: "touch", touch: true},
            {tag: "mouse", touch: false}
        ]
    }

    function test_tapOnSelectionOpensMenu(data) {
        const window = createWindow()
        const item = window.field
        const point = wordPoint(item)
        selectAllText(item)
        if (data.touch) {
            tap(item, point.x, point.y)
        } else {
            mouseClick(item, point.x, point.y)
        }
        tryVerify(function() { return menuOpened(item) })
        tryCompare(item, "selectedText", "alpha beta gamma")
        verify(menuOpened(item))
    }

    // A tap on a selection handle opens the edit menu and keeps the selection
    function test_tapOnHandleOpensMenu_data() {
        return [
            {tag: "start, touch", handle: 0, touch: true},
            {tag: "end, touch", handle: 1, touch: true},
            {tag: "end, mouse", handle: 1, touch: false}
        ]
    }

    function test_tapOnHandleOpensMenu(data) {
        const window = createWindow()
        const item = window.field
        item.forceActiveFocus()
        item.select(6, 10)
        const handle = selectionHandles(item)[data.handle]
        tryCompare(handle, "visible", true)
        if (data.touch) {
            tap(handle, handle.width / 2, handle.height / 2)
        } else {
            mouseClick(handle, handle.width / 2, handle.height / 2)
        }
        tryVerify(function() { return menuOpened(item) })
        tryCompare(item, "selectedText", "beta")
        verify(menuOpened(item))
    }

    // Dragging a handle changes the selection and leaves the menu closed
    function test_dragHandleKeepsMenuClosed() {
        const window = createWindow()
        const item = window.field
        item.forceActiveFocus()
        item.select(6, 10)
        const handle = selectionHandles(item)[1]
        tryCompare(handle, "visible", true)
        const target = item.positionToRectangle(16)
        const start = handle.mapToItem(item, handle.width / 2, handle.height / 2)
        mousePress(item, start.x, start.y)
        for (let i = 1; i <= 10; i++) {
            mouseMove(item, start.x + (target.x - start.x) * i / 10, start.y)
        }
        mouseRelease(item, target.x, start.y)
        compare(item.selectedText, "beta gamma")
        wait(50)
        verify(!menuOpened(item))
    }

    // A tap beside the selection moves the cursor and leaves the menu closed
    function test_tapBesideSelection() {
        const window = createWindow()
        const item = window.field
        item.forceActiveFocus()
        item.select(6, 10)
        const rect = item.positionToRectangle(2)
        tap(item, rect.x, rect.y + rect.height / 2)
        tryCompare(item, "selectedText", "")
        wait(50)
        verify(!menuOpened(item))
    }

    // A long press on the selection opens the edit menu and keeps the selection
    function test_longPressOnSelectionOpensMenu() {
        const window = createWindow()
        const item = window.field
        const point = wordPoint(item)
        selectAllText(item)
        const sequence = touchEvent(item)
        sequence.press(0, item, point.x, point.y).commit()
        wait(Qt.styleHints.mousePressAndHoldInterval + 200)
        sequence.release(0, item, point.x, point.y).commit()
        tryVerify(function() { return menuOpened(item) })
        tryCompare(item, "selectedText", "alpha beta gamma")
        verify(menuOpened(item))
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

    // A text field that never opens its edit menu does not build it
    function test_editMenuBuiltOnFirstUse() {
        const window = createWindow()
        const loader = editMenuLoader(window.field)
        verify(!!loader, "Edit menu loader exists")
        compare(loader.item, null)
    }

    // A right click opens the menu; its items act on the text field
    function test_rightClickMenuSelectsAll() {
        const window = createWindow()
        const item = window.field
        const point = wordPoint(item)
        mouseClick(item, point.x, point.y, Qt.RightButton)
        tryVerify(function() { return menuOpened(item) })
        const menu = editMenuLoader(item).item
        compare(menu.count, 4)
        const selectAll = menu.itemAt(3)
        compare(selectAll.text, "Select all")
        waitForRendering(selectAll)
        mouseClick(selectAll)
        tryVerify(function() { return !menuOpened(item) })
        compare(item.selectedText, "alpha beta gamma")
    }

    function longPress(item, x, y, touch) {
        if (touch) {
            const sequence = touchEvent(item)
            sequence.press(0, item, x, y).commit()
            wait(Qt.styleHints.mousePressAndHoldInterval + 200)
            sequence.release(0, item, x, y).commit()
        } else {
            mousePress(item, x, y)
            wait(Qt.styleHints.mousePressAndHoldInterval + 200)
            mouseRelease(item, x, y)
        }
    }

    // A long press in a read-only TextArea selects the word and opens the menu without Cut and Paste
    function test_longPressReadOnlyOpensMenu_data() {
        return [
            {tag: "touch", touch: true},
            {tag: "mouse", touch: false}
        ]
    }

    function test_longPressReadOnlyOpensMenu(data) {
        const window = createWindow()
        const item = window.viewerText
        const point = wordPoint(item)
        longPress(item, point.x, point.y, data.touch)
        tryCompare(item, "selectedText", "beta")
        tryVerify(function() { return menuOpened(item) })
        const menu = editMenuLoader(item).item
        verify(!menu.itemAt(0).visible, "Cut hidden")
        verify(menu.itemAt(1).visible, "Copy shown")
        verify(!menu.itemAt(2).visible, "Paste hidden")
        const selectAll = menu.itemAt(3)
        // The UI tests of the apps find the items by these names
        compare(selectAll.objectName, "editMenuSelectAll")
        waitForRendering(selectAll)
        mouseClick(selectAll)
        tryVerify(function() { return !menuOpened(item) })
        compare(item.selectedText, item.text)
    }

    // A long press in an editable TextArea also selects the word and opens the menu
    function test_longPressTextAreaOpensMenu() {
        const window = createWindow()
        const item = window.area
        const point = wordPoint(item)
        longPress(item, point.x, point.y, true)
        tryCompare(item, "selectedText", "beta")
        tryVerify(function() { return menuOpened(item) })
        verify(editMenuLoader(item).item.itemAt(0).visible, "Cut shown")
    }

    // A tap beside the selection clears it, also without selectByMouse
    function test_tapClearsReadOnlySelection() {
        const window = createWindow()
        const item = window.viewerText
        item.select(6, 10)
        const rect = item.positionToRectangle(2)
        tap(item, rect.x, rect.y + rect.height / 2)
        tryCompare(item, "selectedText", "")
        wait(50)
        verify(!menuOpened(item))
    }

    // A tap below the text clears the selection, though positionAt() gives the end of the selected text there
    function test_tapBelowTextClearsSelection() {
        const window = createWindow()
        const item = window.note
        item.selectAll()
        tap(item, item.width / 2, item.height - 10)
        tryCompare(item, "selectedText", "")
        wait(50)
        verify(!menuOpened(item))
    }

    // A drag in the read-only TextArea scrolls the Flickable and selects nothing
    function test_dragScrollsReadOnly() {
        const window = createWindow()
        const item = window.viewerText
        const view = window.viewer
        const x = view.width / 2
        const sequence = touchEvent(view)
        sequence.press(0, view, x, 180).commit()
        for (let y = 170; y >= 20; y -= 10) {
            sequence.move(0, view, x, y).commit()
        }
        sequence.release(0, view, x, 20).commit()
        tryVerify(function() { return window.viewer.contentY > 0 })
        compare(item.selectedText, "")
        verify(!menuOpened(item))
    }
}
