import QtQuick
import QtTest

import Nemo.Controls

TestCase {
    id: testCase
    name: "ApplicationWindow"
    when: windowShown

    Component {
        id: windowComponent
        ApplicationWindow {
            property alias page: page
            property int destroyedPages: 0
            initialPage: Page {
                id: page
            }
        }
    }

    Component {
        id: menuWindowComponent
        ApplicationWindow {
            id: menuWindow
            property Item menu
            mainMenu: Item {
                Component.onCompleted: menuWindow.menu = this
            }
            initialPage: Page { }
        }
    }

    Component {
        id: landscapeWindowComponent
        ApplicationWindow {
            property alias page: page
            initialPage: Page {
                id: page
                allowedOrientations: Qt.LandscapeOrientation
            }
        }
    }

    Component {
        id: invertedLandscapeWindowComponent
        ApplicationWindow {
            property alias page: page
            initialPage: Page {
                id: page
                allowedOrientations: Qt.InvertedLandscapeOrientation
            }
        }
    }

    function createWindow(component, width, height) {
        var window = component.createObject(null, {width: width, height: height, visible: true})
        verify(!!window, "Object exists")
        waitForRendering(window.contentItem)
        return window
    }

    // keyboardRect is in window coordinates, as Qt.inputMethod.keyboardRectangle.
    function test_keyboardSize_data() {
        return [
            // Portrait screen, keyboard at the bottom.
            {tag: "portrait", rect: Qt.rect(0, 1040, 720, 400), rotation: 0, width: 720, height: 1440, size: 400},
            // Native landscape screen (the VM): content is not rotated, keyboard at the bottom.
            {tag: "native landscape", rect: Qt.rect(0, 533, 1280, 267), rotation: 0, width: 1280, height: 800,
                size: 267},
            // Portrait screen, content rotated to landscape: the content's bottom is the window's right edge.
            {tag: "rotated landscape", rect: Qt.rect(1040, 0, 400, 720), rotation: 270, width: 1440, height: 720,
                size: 400},
            // Inverted landscape: the content's bottom is the window's left edge.
            {tag: "rotated inverted landscape", rect: Qt.rect(0, 0, 400, 720), rotation: 90, width: 1440,
                height: 720, size: 400},
            // Inverted portrait: the content's bottom is the window's top edge.
            {tag: "inverted portrait", rect: Qt.rect(0, 0, 720, 400), rotation: 180, width: 720, height: 1440,
                size: 400},
            // Keyboard at the side of upright content (Maliit rotated it): no space, the content must stay visible.
            {tag: "keyboard at the side", rect: Qt.rect(793, 0, 487, 800), rotation: 0, width: 1280, height: 800,
                size: 0},
            {tag: "hidden keyboard", rect: Qt.rect(0, 0, 0, 0), rotation: 0, width: 720, height: 1440, size: 0}
        ]
    }

    function test_keyboardSize(data) {
        var window = createWindow(windowComponent, 400, 600)
        compare(window._keyboardSizeAtContentBottom(data.rect, data.rotation, data.width, data.height), data.size)
        window.destroy()
    }

    // A page that the window created is destroyed when it leaves the stack.
    function test_pageIsDestroyed_data() {
        return [
            {tag: "pop", replace: false},
            {tag: "replace", replace: true}
        ]
    }

    function test_pageIsDestroyed(data) {
        var window = createWindow(windowComponent, 400, 600)
        window.push(Qt.resolvedUrl("TestPage.qml"), {window: window})
        tryCompare(window.pageStack, "busy", false)
        compare(window.pageStack.depth, 2)
        compare(window.destroyedPages, 0)
        if (data.replace) {
            window.replace(Qt.resolvedUrl("TestPage.qml"))
        } else {
            window.pop()
        }
        tryVerify(function() { return window.destroyedPages === 1 })
        compare(window.pageStack.depth, data.replace ? 2 : 1)
        window.destroy()
    }

    // The keyboard grows, for example for word suggestions, while the space for it is still animated.
    function test_keyboardGrowsDuringAnimation() {
        var window = createWindow(windowComponent, 400, 800)
        window.pageStack.imSize = 200
        wait(50)
        window.pageStack.imSize = 300
        wait(500)
        compare(window.pageStack.panelSize, 300)
        window.destroy()
    }

    // The menu ends at the bottom of the screen, not below it.
    function test_mainMenuHeight() {
        var window = createWindow(menuWindowComponent, 400, 800)
        var menu = window.menu
        verify(menu.height > 0)
        compare(Math.round(menu.mapToItem(null, 0, menu.height).y), 800)
        window.destroy()
    }

    // The space for the keyboard is taken from the bottom edge of the content, whatever the window shape.
    // edge is the window coordinate of the page's bottom edge: y when the content is upright, x when it is rotated.
    function test_spaceAtContentBottom_data() {
        return [
            {tag: "portrait", component: windowComponent, width: 400, height: 600, rotated: false, edge: 400},
            {tag: "native landscape", component: windowComponent, width: 600, height: 400, rotated: false, edge: 200},
            {tag: "rotated landscape", component: landscapeWindowComponent, width: 400, height: 600, rotated: true,
                edge: 200},
            {tag: "rotated inverted landscape", component: invertedLandscapeWindowComponent, width: 400, height: 600,
                rotated: true, edge: 200}
        ]
    }

    function test_spaceAtContentBottom(data) {
        var window = createWindow(data.component, data.width, data.height)
        window.pageStack.panelSize = 200

        function pageBottomEdge() {
            var bottomLeft = window.page.mapToItem(null, 0, window.page.height)
            var bottomRight = window.page.mapToItem(null, window.page.width, window.page.height)
            if (data.rotated) {
                return Math.round(bottomLeft.x) === Math.round(bottomRight.x) ? Math.round(bottomLeft.x) : -1
            }
            return Math.round(bottomLeft.y) === Math.round(bottomRight.y) ? Math.round(bottomLeft.y) : -1
        }

        // The orientation change is animated.
        tryVerify(function() { return pageBottomEdge() === data.edge }, 2000)
        compare(pageBottomEdge(), data.edge)
        window.destroy()
    }
}
