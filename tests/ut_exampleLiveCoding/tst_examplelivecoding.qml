import QtQuick
import QtQuick.Controls
import QtTest

import Nemo

TestCase {
    id: testCase
    name: "ExampleLiveCoding"
    when: windowShown

    readonly property url examplesDir: Qt.resolvedUrl("../../examples/touch/")

    property QtObject window: null
    property Item page: null
    property Item editor: null
    property string exampleText

    function findItem(item, test) {
        for (let i = 0; i < item.children.length; i++) {
            const child = item.children[i]
            if (test(child)) {
                return child
            }
            const found = findItem(child, test)
            if (found) {
                return found
            }
        }
        return null
    }

    function initTestCase() {
        const component = Qt.createComponent(examplesDir + "glacier-components.qml")
        compare(component.status, Component.Ready, component.errorString())
        window = component.createObject(null, {width: 360, height: 720, visible: true})
        verify(window)
        window.push(examplesDir + "content/LiveCoding.qml")
        tryVerify(() => window.pageStack.depth === 2 && !window.pageStack.busy)
        page = window.pageStack.currentItem
        compare(page.headerTools.title, "Live Coding Arena")
        editor = findItem(page, (child) => child.qmlError !== undefined)
        verify(editor)
        exampleText = editor.text
    }

    function cleanup() {
        if (editor.text !== exampleText) {
            editor.text = exampleText
            tryVerify(() => findItem(page, (child) => child.text === "Click me"), 3000)
        }
    }

    function cleanupTestCase() {
        window.destroy()
    }

    function test_editorUsesTheme() {
        verify(editor.width > 0 && editor.height > 0, "the editor has a size")
        compare(editor.color, Theme.textColor)
        compare(editor.background.color, Theme.backgroundColor)
    }

    function test_buttonExample() {
        verify(editor.text.indexOf("Button {") >= 0)
        compare(editor.qmlError, false)
        // The example is shown without pressing "Update LiveItem"
        const button = findItem(page, (child) => child.text === "Click me")
        verify(button, "the live item shows the Button of the example")
        verify(button.width > 0 && button.height > 0)
        mouseClick(button)
        compare(button.text, "Clicked")
    }

    function test_lineCounterStartsAtOne() {
        editor.cursorPosition = 0
        verify(findItem(page, (child) => child.text === "Line: 1"))
        editor.cursorPosition = editor.text.indexOf("Item {")
        verify(findItem(page, (child) => child.text === "Line: 4"))
    }

    // Code needs no capital at each line start and no dictionary words
    function test_keyboardHintsForCode() {
        verify(editor.inputMethodHints & Qt.ImhNoAutoUppercase)
        verify(editor.inputMethodHints & Qt.ImhNoPredictiveText)
    }

    function test_editorFollowsCursor() {
        const flickable = editor.parent.parent
        verify(flickable instanceof Flickable, "the editor scrolls")
        editor.text = exampleText + "\n".repeat(100)
        editor.cursorPosition = editor.length
        tryVerify(() => flickable.contentY > 0)
        verify(flickable.contentY + flickable.height >= editor.cursorRectangle.y + editor.cursorRectangle.height)
    }

    function test_splitFollowsPageShape() {
        const split = findItem(page, (child) => child instanceof SplitView)
        compare(split.orientation, Qt.Vertical)
        window.width = 720
        window.height = 360
        tryCompare(split, "orientation", Qt.Horizontal)
        window.width = 360
        window.height = 720
        tryCompare(split, "orientation", Qt.Vertical)
    }

    function test_errorBoxFitsItsText() {
        const label = findItem(page, (child) => child.text === "No errors")
        verify(label)
        const box = label.parent.parent.parent
        verify(box.height < 100, "one line takes less than the old fixed height")
    }

    // Typing updates the preview after a pause; an error keeps the last working one
    function test_liveUpdateKeepsPreviewOnError() {
        editor.text = exampleText.replace("Click me", "Live")
        tryVerify(() => findItem(page, (child) => child.text === "Live"), 3000)
        editor.text = exampleText.replace("Item {", "Item {{")
        tryCompare(editor, "qmlError", true, 3000)
        verify(findItem(page, (child) => child.text === "Live"), "the last working preview stays")
    }
}
