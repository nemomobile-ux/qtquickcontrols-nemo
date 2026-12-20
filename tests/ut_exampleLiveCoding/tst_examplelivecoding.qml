import QtQuick
import QtTest

import Nemo

TestCase {
    id: testCase
    name: "ExampleLiveCoding"
    when: windowShown

    readonly property url examplesDir: Qt.resolvedUrl("../../examples/touch/")

    property QtObject window: null
    property Item page: null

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
    }

    function cleanupTestCase() {
        window.destroy()
    }

    function test_editorUsesTheme() {
        const editor = findItem(page, (child) => child.qmlError !== undefined)
        verify(editor)
        verify(editor.width > 0 && editor.height > 0, "the editor has a size")
        compare(editor.color, Theme.textColor)
        compare(editor.background.color, Theme.backgroundColor)
    }

    function test_buttonExample() {
        const editor = findItem(page, (child) => child.qmlError !== undefined)
        verify(editor.text.indexOf("Button {") >= 0)
        compare(editor.qmlError, false)
        // The example is shown without pressing "Update LiveItem"
        const button = findItem(page, (child) => child.text === "Click me")
        verify(button, "the live item shows the Button of the example")
        verify(button.width > 0 && button.height > 0)
        mouseClick(button)
        compare(button.text, "Clicked")
    }
}
