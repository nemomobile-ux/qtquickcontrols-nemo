import QtQuick
import QtTest

import Nemo.Controls

TestCase {
    id: testCase
    name: "BackGesture"
    when: windowShown

    Component {
        id: windowComponent
        ApplicationWindow {
            property alias firstPage: firstPage
            initialPage: Page {
                id: firstPage
            }
        }
    }

    // The first page allows only landscape, so the content is rotated by 270 degrees in a portrait window.
    Component {
        id: rotatedWindowComponent
        ApplicationWindow {
            property alias firstPage: firstPage
            initialPage: Page {
                id: firstPage
                allowedOrientations: Qt.LandscapeOrientation
            }
        }
    }

    // A main menu beside the page stack in landscape, as in glacier-settings.
    Component {
        id: menuWindowComponent
        ApplicationWindow {
            property alias firstPage: firstPage
            mainMenuWidth: 200
            mainMenu: Item {}
            initialPage: Page {
                id: firstPage
            }
        }
    }

    Component {
        id: pageComponent
        Page {
            id: clickablePage
            property int clicks: 0
            headerTools: HeaderToolsLayout {
                showBackButton: true
            }
            MouseArea {
                anchors.fill: parent
                onClicked: clickablePage.clicks++
            }
        }
    }

    property var window: null
    property var secondPage: null

    function openWindow(component, width, height) {
        window = component.createObject(null, {width: width, height: height, visible: true})
        verify(!!window, "Object exists")
        waitForRendering(window.contentItem)
        secondPage = window.pageStack.push(pageComponent, {allowedOrientations: window.firstPage.allowedOrientations})
        tryCompare(window.pageStack, "busy", false)
        tryCompare(window.pageStack, "depth", 2)
        // The orientation change is animated.
        tryVerify(function() { return !window.pageStack.orientationTransitionRunning })
        wait(400)
    }

    function cleanup() {
        if (window) {
            window.destroy()
            window = null
        }
    }

    // Point in window coordinates for a point in page stack coordinates (the page stack itself doesn't move).
    function stackPoint(x, y) {
        return window.pageStack.mapToItem(null, x, y)
    }

    // Drags slowly from stack x = 20 to stack x = 20 + distance in the middle of the page and keeps the finger down.
    function dragFromEdge(distance) {
        var y = window.pageStack.height / 2
        var start = stackPoint(20, y)
        mousePress(window.contentItem, start.x, start.y)
        for (var moved = 10; moved <= distance; moved += 10) {
            var point = stackPoint(20 + moved, y)
            mouseMove(window.contentItem, point.x, point.y, 50, Qt.LeftButton)
        }
        // Hold still, so the release has no speed.
        wait(200)
        point = stackPoint(20 + distance, y)
        mouseMove(window.contentItem, point.x, point.y, 50, Qt.LeftButton)
        wait(200)
        return point
    }

    function test_snapBack_data() {
        return [
            {tag: "portrait", component: windowComponent, width: 400, height: 600},
            {tag: "rotated content", component: rotatedWindowComponent, width: 400, height: 600}
        ]
    }

    // Less than the threshold (a quarter of the page): the page follows the finger and goes back on release.
    function test_snapBack(data) {
        openWindow(data.component, data.width, data.height)
        var stackWidth = window.pageStack.width
        var point = dragFromEdge(stackWidth / 8)

        fuzzyCompare(secondPage.x, stackWidth / 8, 1)
        verify(window.firstPage.visible)
        fuzzyCompare(window.firstPage.x, (stackWidth / 8 - stackWidth) / 3, 1)

        mouseRelease(window.contentItem, point.x, point.y)
        tryCompare(secondPage, "x", 0)
        // Hidden when the animation ends, which can be after x has reached 0
        tryCompare(window.firstPage, "visible", false)
        compare(window.pageStack.depth, 2)
        compare(window.pageStack.currentItem, secondPage)
        compare(window.firstPage.x, 0)
        // The drag doesn't click the page.
        compare(secondPage.clicks, 0)
    }

    function test_pop_data() {
        return test_snapBack_data()
    }

    // Past the threshold: release goes back to the first page.
    function test_pop(data) {
        openWindow(data.component, data.width, data.height)
        var stackWidth = window.pageStack.width
        var point = dragFromEdge(stackWidth / 2)

        fuzzyCompare(secondPage.x, stackWidth / 2, 1)
        fuzzyCompare(window.firstPage.x, -stackWidth / 6, 1)

        mouseRelease(window.contentItem, point.x, point.y)
        tryCompare(window.pageStack, "depth", 1)
        compare(window.pageStack.currentItem, window.firstPage)
        compare(window.firstPage.x, 0)
        verify(window.firstPage.visible)
    }

    // A fast short flick goes back too.
    function test_flick() {
        openWindow(windowComponent, 400, 600)
        var y = window.pageStack.height / 2
        var start = stackPoint(20, y)
        var end = stackPoint(80, y)
        mousePress(window.contentItem, start.x, start.y)
        mouseMove(window.contentItem, start.x + 20, start.y, 10, Qt.LeftButton)
        mouseMove(window.contentItem, start.x + 40, start.y, 10, Qt.LeftButton)
        mouseMove(window.contentItem, end.x, end.y, 10, Qt.LeftButton)
        mouseRelease(window.contentItem, end.x, end.y, Qt.LeftButton, Qt.NoModifier, 10)
        tryCompare(window.pageStack, "depth", 1)
    }

    // A tap in the edge area reaches the page, a drag that starts outside the edge area doesn't move the page.
    function test_tapAndDragOutsideEdge() {
        openWindow(windowComponent, 400, 600)
        var y = window.pageStack.height / 2
        var point = stackPoint(20, y)
        mouseClick(window.contentItem, point.x, point.y)
        tryCompare(secondPage, "clicks", 1)

        var start = stackPoint(200, y)
        mousePress(window.contentItem, start.x, start.y)
        for (var moved = 10; moved <= 150; moved += 10) {
            point = stackPoint(200 + moved, y)
            mouseMove(window.contentItem, point.x, point.y, 20, Qt.LeftButton)
        }
        compare(secondPage.x, 0)
        mouseRelease(window.contentItem, point.x, point.y)
        wait(300)
        compare(window.pageStack.depth, 2)
    }

    // A vertical drag in the edge area is not a back gesture.
    function test_verticalDrag() {
        openWindow(windowComponent, 400, 600)
        var point = stackPoint(20, 100)
        mousePress(window.contentItem, point.x, point.y)
        for (var moved = 10; moved <= 200; moved += 10) {
            point = stackPoint(20, 100 + moved)
            mouseMove(window.contentItem, point.x, point.y, 20, Qt.LeftButton)
        }
        compare(secondPage.x, 0)
        mouseRelease(window.contentItem, point.x, point.y)
        wait(300)
        compare(window.pageStack.depth, 2)
    }

    // In landscape the header is at the left edge, next to the page stack: a swipe on it is for the header drawer.
    function test_swipeOnHeader() {
        openWindow(windowComponent, 600, 400)
        verify(!window.isUiPortrait)
        var y = window.pageStack.height / 2
        var point = stackPoint(-20, y)
        mousePress(window.contentItem, point.x, point.y)
        for (var moved = 10; moved <= 200; moved += 10) {
            point = stackPoint(-20 + moved, y)
            mouseMove(window.contentItem, point.x, point.y, 20, Qt.LeftButton)
        }
        compare(secondPage.x, 0)
        mouseRelease(window.contentItem, point.x, point.y)
        wait(300)
        compare(window.pageStack.depth, 2)
    }

    function test_disabled() {
        openWindow(windowComponent, 400, 600)
        window.allowExtendedEvents = false
        var point = dragFromEdge(window.pageStack.width / 2)
        compare(secondPage.x, 0)
        mouseRelease(window.contentItem, point.x, point.y)
        wait(300)
        compare(window.pageStack.depth, 2)
    }

    // The first page is not shown again beside the main menu; deeper pages still go back.
    function test_besideMainMenu() {
        openWindow(menuWindowComponent, 800, 400)
        verify(window._isSideBySideMainMenuVisible())
        var point = dragFromEdge(window.pageStack.width / 2)
        compare(secondPage.x, 0)
        compare(window.firstPage.visible, false)
        mouseRelease(window.contentItem, point.x, point.y)
        wait(300)
        compare(window.pageStack.depth, 2)

        var thirdPage = window.pageStack.push(pageComponent)
        tryCompare(window.pageStack, "busy", false)
        point = dragFromEdge(window.pageStack.width / 2)
        compare(Math.round(thirdPage.x), Math.round(window.pageStack.width / 2))
        verify(secondPage.visible)
        mouseRelease(window.contentItem, point.x, point.y)
        tryCompare(window.pageStack, "depth", 2)
        compare(window.pageStack.currentItem, secondPage)
    }

    // With the gesture at the right edge the page moves to the left.
    function test_rightEdge() {
        openWindow(windowComponent, 400, 600)
        window.backGestureEdge = Qt.RightEdge
        var stackWidth = window.pageStack.width
        var y = window.pageStack.height / 2
        var point = stackPoint(stackWidth - 20, y)
        mousePress(window.contentItem, point.x, point.y)
        for (var moved = 10; moved <= stackWidth / 2; moved += 10) {
            point = stackPoint(stackWidth - 20 - moved, y)
            mouseMove(window.contentItem, point.x, point.y, 50, Qt.LeftButton)
        }
        wait(200)
        fuzzyCompare(secondPage.x, -stackWidth / 2, 1)
        fuzzyCompare(window.firstPage.x, stackWidth / 6, 1)
        mouseRelease(window.contentItem, point.x, point.y)
        tryCompare(window.pageStack, "depth", 1)
    }

    // A tap on the back button right after a back gesture goes back again: the header shows the tools of the new page
    // at once, the page has already moved.
    function test_backButtonAfterGesture_data() {
        return [
            {tag: "portrait", width: 400, height: 600},
            {tag: "landscape", width: 600, height: 400}
        ]
    }

    function test_backButtonAfterGesture(data) {
        openWindow(windowComponent, data.width, data.height)
        var thirdPage = window.pageStack.push(pageComponent)
        tryCompare(window.pageStack, "busy", false)
        tryCompare(window.header, "opacity", 1)
        var point = dragFromEdge(window.pageStack.width / 2)
        mouseRelease(window.contentItem, point.x, point.y)
        tryCompare(window.pageStack, "depth", 2)
        compare(window.pageStack.currentItem, secondPage)

        var backButton = secondPage.headerTools.children[0]
        verify(backButton.visible, "The back button of the second page is shown")
        var center = backButton.mapToItem(null, backButton.width / 2, backButton.height / 2)
        mouseClick(window.contentItem, center.x, center.y)
        tryCompare(window.pageStack, "depth", 1)
    }
}
