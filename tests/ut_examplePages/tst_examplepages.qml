import QtQuick
import QtTest

TestCase {
    id: testCase
    name: "ExamplePages"
    when: windowShown

    readonly property url examplesDir: Qt.resolvedUrl("../../examples/touch/")

    property QtObject window: null

    function initTestCase() {
        const component = Qt.createComponent(examplesDir + "glacier-components.qml")
        compare(component.status, Component.Ready, component.errorString())
        window = component.createObject(null, {width: 360, height: 720, visible: true})
        verify(window)
    }

    function cleanupTestCase() {
        window.destroy()
    }

    // The main menu is a ListView inside a Loader of the window
    function findMenuModel(item) {
        for (let i = 0; i < item.children.length; i++) {
            const child = item.children[i]
            if (child.model && child.model.count > 0 && child.model.get(0).page !== undefined) {
                return child.model
            }
            const found = findMenuModel(child)
            if (found) {
                return found
            }
        }
        return null
    }

    // The pages listed in the main menu of the examples app
    function pages() {
        const model = findMenuModel(window.contentItem)
        verify(model, "main menu found")
        let result = []
        for (let i = 0; i < model.count; i++) {
            result.push({ tag: model.get(i).title, page: model.get(i).page })
        }
        return result
    }

    // The app loads its pages from the resource file
    function test_pageInResources_data() {
        return pages()
    }

    function test_pageInResources(data) {
        const request = new XMLHttpRequest()
        request.open("GET", examplesDir + "glacier-components.qrc", false)
        request.send()
        verify(request.responseText.indexOf("<file>" + data.page + "</file>") >= 0,
               data.page + " is missing in glacier-components.qrc")
    }

    // The main menu as a ListView
    function findMenu(item) {
        for (let i = 0; i < item.children.length; i++) {
            const child = item.children[i]
            if (child.model && child.model.count > 0 && child.itemAtIndex !== undefined) {
                return child
            }
            const found = findMenu(child)
            if (found) {
                return found
            }
        }
        return null
    }

    // In landscape the menu stays beside the page and marks the page that is open
    function test_menuMarksOpenPage() {
        window.width = 720
        window.height = 360
        const menu = findMenu(window.contentItem)
        verify(menu, "main menu found")
        tryVerify(() => menu.visible && menu.itemAtIndex(2) !== null && menu.itemAtIndex(2).width > 0)
        for (const index of [1, 2]) {
            mouseClick(menu.itemAtIndex(index))
            tryVerify(() => window.pageStack.depth === 2 && !window.pageStack.busy)
            for (let i = 0; i < 3; i++) {
                compare(menu.itemAtIndex(i).selected, i === index, "item " + i + " after a tap on " + index)
            }
        }
        window.pageStack.pop()
        tryVerify(() => window.pageStack.depth === 1 && !window.pageStack.busy)
        compare(menu.itemAtIndex(2).selected, false)
        window.width = 360
        window.height = 720
    }

    function test_sizesPage() {
        const sizes = pages().find((entry) => entry.page === "content/SizesPage.qml")
        verify(sizes, "the examples app has a Sizes page")
        window.push(examplesDir + sizes.page)
        tryVerify(() => window.pageStack.depth === 2 && !window.pageStack.busy)
        compare(window.pageStack.currentItem.headerTools.title, "Sizes")
    }
}
