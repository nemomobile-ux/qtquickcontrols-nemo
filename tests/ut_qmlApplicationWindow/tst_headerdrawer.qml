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
}
