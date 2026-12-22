import QtQuick
import QtQuick.Controls
import QtTest

import Nemo.Controls

TestCase {
    id: testCase
    name: "Orientation"
    when: windowShown

    Component {
        id: windowComponent
        ApplicationWindow {
            width: 400
            height: 800
            visible: true
            _screenOrientation: Qt.PortraitOrientation
            initialPage: Page {}
        }
    }

    Component {
        id: plainWindowComponent
        ApplicationWindow {
            width: 800
            height: 400
            visible: true
            initialPage: Page {}
        }
    }

    Component {
        id: pageComponent
        Page {}
    }

    Component {
        id: landscapePageComponent
        Page {
            allowedOrientations: Qt.LandscapeOrientation
        }
    }

    Component {
        id: toolsPageComponent
        Page {
            headerTools: HeaderToolsLayout {
                title: "Landscape"
            }
        }
    }

    function createWindow() {
        var window = createTemporaryObject(windowComponent, testCase)
        verify(!!window, "Object exists")
        waitForRendering(window.contentItem)
        return window
    }

    // Window coordinates of the top of the page: the edge that the content shows as "up"
    function upDirection(window) {
        var page = window.pageStack.currentItem
        var top = page.mapToItem(null, page.width / 2, 0)
        var bottom = page.mapToItem(null, page.width / 2, page.height)
        if (Math.abs(top.x - bottom.x) > Math.abs(top.y - bottom.y)) {
            return top.x < bottom.x ? "left" : "right"
        }
        return top.y < bottom.y ? "top" : "bottom"
    }

    function test_followsScreen_data() {
        return [
            // Not turned: the content keeps the orientation of the screen (landscape here, portrait on a phone)
            {tag: "top side up", orientation: Qt.PortraitOrientation, up: "top", portrait: true,
             content: Screen.primaryOrientation},
            // Qt's Wayland client reports InvertedLandscape when the right side of the phone is up
            {tag: "right side up", orientation: Qt.InvertedLandscapeOrientation, up: "right", portrait: false,
             content: Qt.LandscapeOrientation},
            {tag: "left side up", orientation: Qt.LandscapeOrientation, up: "left", portrait: false,
             content: Qt.InvertedLandscapeOrientation},
            {tag: "upside down", orientation: Qt.InvertedPortraitOrientation, up: "bottom", portrait: true,
             content: Qt.InvertedPortraitOrientation}
        ]
    }

    function test_followsScreen(data) {
        var window = createWindow()
        tryVerify(function() { return upDirection(window) === "top" })
        compare(window.isUiPortrait, true)

        window._screenOrientation = data.orientation
        tryVerify(function() { return upDirection(window) === data.up }, 2000)
        compare(window.isUiPortrait, data.portrait)
        // Maliit rotates the keyboard by this value, so it is the orientation that the content is drawn in
        compare(window.contentOrientation, data.content)

        // The page fills the window apart from the header
        var page = window.pageStack.currentItem
        compare(page.width > page.height, !data.portrait)

        window._screenOrientation = Qt.PortraitOrientation
        tryVerify(function() { return upDirection(window) === "top" }, 2000)
        compare(window.isUiPortrait, true)
        compare(window.contentOrientation, Screen.primaryOrientation)
    }

    // The screen of the offscreen platform is landscape, as a desktop or a virtual machine: no rotation
    function test_landscapeScreen() {
        compare(Screen.primaryOrientation, Qt.LandscapeOrientation)
        var window = createTemporaryObject(plainWindowComponent, testCase)
        waitForRendering(window.contentItem)
        wait(500)
        compare(upDirection(window), "top")
        compare(window.isUiPortrait, false)
        // Maliit turns the keyboard by the angle between this and the screen: it must not turn it here
        compare(window.contentOrientation, Qt.LandscapeOrientation)
    }

    function test_newPageKeepsOrientation() {
        var window = createWindow()
        window._screenOrientation = Qt.LandscapeOrientation
        tryVerify(function() { return upDirection(window) === "left" }, 2000)

        window.pageStack.push(pageComponent)
        tryCompare(window.pageStack, "busy", false)
        wait(500)
        compare(upDirection(window), "left")
    }

    // A page that allows one orientation keeps it, the page below it follows the screen again
    function test_pageRestrictsOrientation() {
        var window = createWindow()
        window.pageStack.push(landscapePageComponent)
        tryVerify(function() { return upDirection(window) === "left" }, 2000)
        window._screenOrientation = Qt.InvertedLandscapeOrientation
        wait(500)
        compare(upDirection(window), "left")

        window.pageStack.pop()
        tryVerify(function() { return upDirection(window) === "right" }, 2000)
    }

    // The page slides in first and turns after that; a fade and a slide at the same time look jerky
    function test_turnsAfterSlide() {
        var window = createWindow()
        var busyWhileTurning = []
        window.pageStack.orientationTransitionRunningChanged.connect(function() {
            if (window.pageStack.orientationTransitionRunning) {
                busyWhileTurning.push(window.pageStack.busy)
            }
        })
        window.pageStack.push(landscapePageComponent)
        verify(window.pageStack.busy)
        tryVerify(function() { return upDirection(window) === "left" }, 3000)
        compare(busyWhileTurning, [false])
    }

    // Applications change their pages when isUiPortrait changes, so it must not change back and forth
    function test_rotatesOnce() {
        var window = createWindow()
        var content = window.pageStack.parent
        var portraitChanges = 0
        var sizes = []
        window.isUiPortraitChanged.connect(function() { portraitChanges++ })
        content.widthChanged.connect(function() { sizes.push(content.width) })

        window._screenOrientation = Qt.LandscapeOrientation
        tryVerify(function() { return upDirection(window) === "left" }, 2000)
        wait(500)
        compare(portraitChanges, 1)
        compare(sizes, [800])
        compare(content.opacity, 1)

        window._screenOrientation = Qt.PortraitOrientation
        tryVerify(function() { return upDirection(window) === "top" }, 2000)
        wait(500)
        compare(portraitChanges, 2)
        compare(sizes, [800, 400])
    }

    // An application can show another page in landscape: its header appears together with the page, without its own fade
    function test_headerChangesWithRotation() {
        var window = createWindow()
        tryCompare(window.header, "opacity", 1)
        wait(600)
        window.isUiPortraitChanged.connect(function() {
            window.pageStack.push(toolsPageComponent, {}, StackView.Immediate)
        })
        var lowestOpacity = 1
        window.header.opacityChanged.connect(function() {
            lowestOpacity = Math.min(lowestOpacity, window.header.opacity)
        })

        window._screenOrientation = Qt.LandscapeOrientation
        tryVerify(function() { return window.pageStack.depth === 2 }, 2000)
        compare(window.header.toolBarLayout.title, "Landscape")
        wait(600)
        compare(lowestOpacity, 1)
        compare(window.header.opacity, 1)
    }
}
