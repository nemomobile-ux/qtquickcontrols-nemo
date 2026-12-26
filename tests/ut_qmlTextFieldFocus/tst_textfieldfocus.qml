import QtQuick
import QtTest

import Nemo.Controls

TestCase {
    id: testCase
    name: "TextFieldFocus"
    when: windowShown

    Component {
        id: windowComponent
        ApplicationWindow {
            property alias first: firstField
            property alias second: secondField
            property alias page: testPage
            property alias noFocusButton: noFocusButton
            property alias button: button
            // Each loss of focus closes the on-screen keyboard
            property int firstFocusLost: 0

            width: 400
            height: 800
            visible: true
            initialPage: Page {
                id: testPage
                TextField {
                    id: firstField
                    y: 100
                    width: parent.width
                    text: "first"
                    onActiveFocusChanged: if (!activeFocus) firstFocusLost++
                }
                TextField {
                    id: secondField
                    y: 200
                    width: parent.width
                }
                Button {
                    id: noFocusButton
                    y: 300
                    focusPolicy: Qt.NoFocus
                    text: "no focus"
                }
                Button {
                    id: button
                    y: 400
                    text: "focus"
                }
            }
        }
    }

    function createWindow() {
        var window = createTemporaryObject(windowComponent, testCase)
        verify(!!window, "Object exists")
        waitForRendering(window.contentItem)
        touch(window.first, 20, 10)
        tryCompare(window.first, "activeFocus", true)
        return window
    }

    function touch(item, x, y) {
        var sequence = touchEvent(item)
        sequence.press(0, item, x, y).commit()
        sequence.release(0, item, x, y).commit()
    }

    function test_tapInSameFieldKeepsFocus() {
        var window = createWindow()
        touch(window.first, 40, 10)
        wait(50)
        compare(window.firstFocusLost, 0)
        verify(window.first.activeFocus)
    }

    function test_tapInOtherFieldMovesFocus() {
        var window = createWindow()
        touch(window.second, 20, 10)
        tryCompare(window.second, "activeFocus", true)
        wait(50)
        compare(window.firstFocusLost, 1)
        verify(window.second.activeFocus)
    }

    function test_tapOutsideRemovesFocus() {
        var window = createWindow()
        touch(window.page, 200, 500)
        tryCompare(window.first, "activeFocus", false)
    }

    function test_clickOutsideRemovesFocus() {
        var window = createWindow()
        mouseClick(window.page, 200, 500)
        tryCompare(window.first, "activeFocus", false)
    }

    // A button that does not take the focus, e.g. "Insert" next to an editor, keeps the keyboard open
    function test_tapOnNoFocusButtonKeepsFocus() {
        var window = createWindow()
        var clickSpy = createTemporaryQmlObject("import QtTest; SignalSpy { signalName: \"clicked\" }", testCase)
        clickSpy.target = window.noFocusButton
        touch(window.noFocusButton, 10, 10)
        compare(clickSpy.count, 1)
        wait(50)
        compare(window.firstFocusLost, 0)
        verify(window.first.activeFocus)
    }

    function test_clickOnNoFocusButtonKeepsFocus() {
        var window = createWindow()
        mouseClick(window.noFocusButton, 10, 10)
        wait(50)
        compare(window.firstFocusLost, 0)
        verify(window.first.activeFocus)
    }

    function test_tapOnButtonRemovesFocus() {
        var window = createWindow()
        touch(window.button, 10, 10)
        tryCompare(window.first, "activeFocus", false)
    }

    function test_scrollKeepsFocus() {
        var window = createWindow()
        var sequence = touchEvent(window.page)
        sequence.press(0, window.page, 200, 600).commit()
        sequence.move(0, window.page, 200, 500).commit()
        sequence.move(0, window.page, 200, 400).commit()
        sequence.release(0, window.page, 200, 400).commit()
        wait(50)
        compare(window.firstFocusLost, 0)
        verify(window.first.activeFocus)
    }

    // A field without focus must not stay registered: it blocks the Return and Backspace keys as back keys
    function test_fieldIsUnregistered() {
        var window = createWindow()
        compare(NemoFocus.edit, window.first)
        window.first.focus = false
        compare(NemoFocus.edit, null)
    }
}
