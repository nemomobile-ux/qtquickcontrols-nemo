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

    function test_sizesPage() {
        const sizes = pages().find((entry) => entry.page === "content/SizesPage.qml")
        verify(sizes, "the examples app has a Sizes page")
        window.push(examplesDir + sizes.page)
        tryVerify(() => window.pageStack.depth === 2 && !window.pageStack.busy)
        compare(window.pageStack.currentItem.headerTools.title, "Sizes")
    }
}
