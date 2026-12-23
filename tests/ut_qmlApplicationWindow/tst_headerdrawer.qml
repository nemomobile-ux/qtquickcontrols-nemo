import QtQuick
import QtTest

import Nemo.Controls

TestCase {
    id: testCase
    name: "HeaderDrawer"
    when: windowShown

    Component {
        id: drawerWindowComponent
        ApplicationWindow {
            initialPage: Page {
                headerTools: HeaderToolsLayout {
                    title: "Drawer"
                    drawerLevels: [
                        Rectangle {
                            width: 200
                            height: 50
                        }
                    ]
                }
            }
        }
    }

    Component {
        id: noDrawerWindowComponent
        ApplicationWindow {
            initialPage: Page {
                headerTools: HeaderToolsLayout {
                    title: "No drawer"
                    drawerLevels: []
                }
            }
        }
    }

    Component {
        id: buttonDrawerWindowComponent
        ApplicationWindow {
            property alias button: button
            initialPage: Page {
                headerTools: HeaderToolsLayout {
                    title: "Drawer"
                    drawerLevels: [
                        Button {
                            id: button
                            text: "Drawer button"
                        }
                    ]
                }
            }
        }
    }

    // A page with a drawer and an area that counts the presses and taps that reach the page
    Component {
        id: pageAreaWindowComponent
        ApplicationWindow {
            property alias pageArea: pageArea
            initialPage: Page {
                headerTools: HeaderToolsLayout {
                    title: "Drawer"
                    drawerLevels: [
                        Rectangle {
                            width: 200
                            height: 50
                        }
                    ]
                }
                MouseArea {
                    id: pageArea
                    property int presses: 0
                    property int clicks: 0
                    anchors.fill: parent
                    onPressed: presses++
                    onClicked: clicks++
                }
            }
        }
    }

    function createWindow(component, width, height) {
        const window = createTemporaryObject(component, null, {width: width, height: height, visible: true})
        verify(!!window, "Object exists")
        waitForRendering(window.contentItem)
        tryCompare(window.pageStack, "busy", false)
        return window
    }

    function findIndicator(item) {
        if (String(item).indexOf("HeaderToolsIndicator") === 0) {
            return item
        }
        for (let i = 0; i < item.children.length; i++) {
            const found = findIndicator(item.children[i])
            if (found) {
                return found
            }
        }
        return null
    }

    function drawerOpen(window) {
        return window.isUiPortrait ? window.header.y === 0 : window.header.x === 0
    }

    function orientations() {
        return [
            {tag: "portrait", width: 400, height: 600},
            {tag: "landscape", width: 600, height: 400}
        ]
    }

    // The closed drawer of the header shows a handle on the side it comes from (the top in portrait, the left in
    // landscape); a tap on the handle opens the drawer
    function test_drawerHint_data() {
        return orientations()
    }

    function test_drawerHint(data) {
        const window = createWindow(drawerWindowComponent, data.width, data.height)
        verify(!drawerOpen(window))
        const indicator = findIndicator(window.header)
        verify(indicator)
        tryCompare(indicator, "visible", true)

        // The handle is on the screen, apart from its edge, so it does not look like a border of the window
        const topLeft = indicator.mapToItem(null, 0, 0)
        if (window.isUiPortrait) {
            verify(topLeft.y > 0)
            verify(indicator.width < window.width / 2)
        } else {
            verify(topLeft.x > 0)
            verify(indicator.height < window.height / 2)
        }
        verify(topLeft.x + indicator.width <= window.width && topLeft.y + indicator.height <= window.height)

        mouseClick(indicator)
        tryVerify(function() { return drawerOpen(window) })
    }

    // A page without drawer levels has no handle
    function test_noDrawerHint_data() {
        return orientations()
    }

    function test_noDrawerHint(data) {
        const window = createWindow(noDrawerWindowComponent, data.width, data.height)
        const indicator = findIndicator(window.header)
        verify(indicator)
        verify(!indicator.visible)
    }

    // Nothing of the closed drawer shows at the top edge in portrait, not even the shadow below its button
    function test_closedDrawerHidden() {
        const window = createWindow(buttonDrawerWindowComponent, 400, 600)
        verify(!drawerOpen(window))
        const image = grabImage(window.contentItem)
        const buttonCenter = window.button.mapToItem(window.contentItem, window.button.width / 2, 0).x
        compare(String(image.pixel(buttonCenter, 0)), String(image.pixel(5, 0)))

        window.header.slideDrawerTo(0)
        tryVerify(function() { return drawerOpen(window) })
        waitForRendering(window.contentItem)
        const openImage = grabImage(window.contentItem)
        const center = window.button.mapToItem(window.contentItem, window.button.width / 2, window.button.height / 2)
        verify(String(openImage.pixel(center.x, center.y)) !== String(openImage.pixel(5, 0)),
               "the open drawer shows the button")
    }

    function drawerClosed(window) {
        return window.isUiPortrait ? window.header.y === window.header.closedY
                                   : window.header.x === window.header.closedX
    }

    function openDrawer(window) {
        mouseClick(findIndicator(window.header))
        tryVerify(function() { return drawerOpen(window) })
    }

    // Window coordinates of a point of the content, which turns with the page: (x, y) as fractions of its size
    function contentPoint(window, x, y) {
        const content = window.header.parent
        return content.mapToItem(window.contentItem, content.width * x, content.height * y)
    }

    // A touch drag from (x, y) by (dx, dy), as fractions of the content size, in steps
    function swipe(window, x, y, dx, dy) {
        const sequence = touchEvent(window.contentItem)
        const start = contentPoint(window, x, y)
        sequence.press(0, window.contentItem, start.x, start.y).commit()
        const steps = 8
        for (let i = 1; i <= steps; i++) {
            wait(10)
            const point = contentPoint(window, x + dx * i / steps, y + dy * i / steps)
            sequence.move(0, window.contentItem, point.x, point.y).commit()
        }
        const end = contentPoint(window, x + dx, y + dy)
        sequence.release(0, window.contentItem, end.x, end.y).commit()
    }

    function tap(window, x, y) {
        const sequence = touchEvent(window.contentItem)
        const point = contentPoint(window, x, y)
        sequence.press(0, window.contentItem, point.x, point.y).commit()
        sequence.release(0, window.contentItem, point.x, point.y).commit()
    }

    function pageWindow(data) {
        const window = createWindow(pageAreaWindowComponent, data.width, data.height)
        if (data.rotated) {
            // A page that allows only landscape in a portrait window: the content turns by 270 degrees
            window.pageStack.currentItem.allowedOrientations = Qt.LandscapeOrientation
            tryVerify(function() { return !window.isUiPortrait && !window.pageStack.orientationTransitionRunning })
            wait(400)
        }
        return window
    }

    // While the drawer is open, a tap on the page closes it and does not reach the page
    function test_tapOnPageCloses_data() {
        return [
            {tag: "portrait", width: 400, height: 600},
            {tag: "landscape", width: 600, height: 400},
            {tag: "rotated landscape", width: 400, height: 600, rotated: true}
        ]
    }

    function test_tapOnPageCloses(data) {
        const window = pageWindow(data)
        openDrawer(window)
        tap(window, 0.7, 0.7)
        tryVerify(function() { return drawerClosed(window) })
        compare(window.pageArea.presses, 0)
        compare(window.pageArea.clicks, 0)

        // The closed drawer leaves the page its taps
        tap(window, 0.7, 0.7)
        tryCompare(window.pageArea, "clicks", 1)
        verify(drawerClosed(window))
    }

    // While the drawer is open, a swipe on the page toward the drawer (up in portrait, left in landscape) closes it;
    // a swipe the other way leaves it open
    function test_swipeOnPage_data() {
        return [
            {tag: "portrait, up", width: 400, height: 600, dx: 0, dy: -0.3, closes: true},
            {tag: "portrait, down", width: 400, height: 600, dx: 0, dy: 0.2, closes: false},
            {tag: "landscape, left", width: 600, height: 400, dx: -0.3, dy: 0, closes: true},
            {tag: "landscape, right", width: 600, height: 400, dx: 0.2, dy: 0, closes: false},
            {tag: "rotated landscape, left", width: 400, height: 600, rotated: true, dx: -0.3, dy: 0, closes: true},
            {tag: "rotated landscape, right", width: 400, height: 600, rotated: true, dx: 0.2, dy: 0, closes: false}
        ]
    }

    function test_swipeOnPage(data) {
        const window = pageWindow(data)
        openDrawer(window)
        swipe(window, 0.6, 0.7, data.dx, data.dy)
        if (data.closes) {
            tryVerify(function() { return drawerClosed(window) })
        } else {
            wait(500)
            verify(drawerOpen(window))
        }
        compare(window.pageArea.presses, 0)
        compare(window.pageArea.clicks, 0)
    }
}
