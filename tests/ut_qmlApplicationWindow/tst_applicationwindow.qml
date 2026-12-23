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

    Component {
        id: fullscreenPageComponent
        Page {
            headerShown: false
        }
    }

    // A page with headerShown false gets the whole window; the header and the main menu come back with the
    // previous page
    function test_pageHidesHeader_data() {
        return [
            {tag: "portrait", width: 400, height: 600},
            {tag: "landscape", width: 600, height: 400}
        ]
    }

    function test_pageHidesHeader(data) {
        var window = createWindow(menuWindowComponent, data.width, data.height)
        var header = window.header
        var firstPage = window.pageStack.currentItem
        var page = window.pageStack.push(fullscreenPageComponent)
        tryCompare(window.pageStack, "busy", false)

        verify(!header.visible)
        verify(!window.menu.visible || !window._isSideBySideMainMenuVisible())
        compare(page.mapToItem(null, 0, 0), Qt.point(0, 0))
        compare(page.width, data.width)
        compare(page.height, data.height)

        page.headerShown = true
        verify(header.visible)
        verify(page.width * page.height < data.width * data.height)

        page.headerShown = false
        window.pageStack.pop()
        tryCompare(window.pageStack, "busy", false)
        compare(window.pageStack.currentItem, firstPage)
        verify(header.visible)
        verify(window.menu.visible)
        window.destroy()
    }

    Component {
        id: backButtonWindowComponent
        ApplicationWindow {
            property alias layout: layout
            initialPage: Page {
                headerTools: HeaderToolsLayout {
                    id: layout
                    showBackButton: true
                }
            }
        }
    }

    Component {
        id: backButtonPageComponent
        Page {
            property alias layout: layout
            headerTools: HeaderToolsLayout {
                id: layout
                showBackButton: true
            }
        }
    }

    function createWindow(component, width, height) {
        var window = component.createObject(null, {width: width, height: height, visible: true})
        verify(!!window, "Object exists")
        waitForRendering(window.contentItem)
        return window
    }

    SignalSpy {
        id: backSpy
        signalName: "goBack"
    }

    // One key press goes back by one page, not two.
    function test_backKey_data() {
        return [
            {tag: "Escape", key: Qt.Key_Escape, extended: true, count: 1},
            {tag: "Return", key: Qt.Key_Return, extended: true, count: 1},
            {tag: "Backspace", key: Qt.Key_Backspace, extended: true, count: 1},
            {tag: "Escape, extended events off", key: Qt.Key_Escape, extended: false, count: 0}
        ]
    }

    function test_backKey(data) {
        var window = createWindow(windowComponent, 400, 600)
        window.allowExtendedEvents = data.extended
        window.requestActivate()
        tryCompare(window, "active", true)
        backSpy.target = window
        backSpy.clear()
        keyClick(data.key)
        compare(backSpy.count, data.count)
        backSpy.target = null
        window.destroy()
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

    // push() returns the new page, as StackView.push() does, so a caller can connect to its signals
    function test_pushReturnsPage() {
        var window = createWindow(windowComponent, 400, 600)
        var page = window.push(Qt.resolvedUrl("TestPage.qml"), {window: window})
        verify(page)
        compare(page.window, window)
        tryCompare(window.pageStack, "busy", false)
        compare(window.pageStack.currentItem, page)
        window.destroy()
    }

    // The main menu opens its pages with switchPage(), a page opens its sub-pages with push(). Beside the menu
    // (landscape) the chosen page replaces the pages above the first page; a sub-page is pushed, so the page below it
    // stays for back. In portrait the menu is on the first page and every page is pushed.
    function test_mainMenuSwitchesPage_data() {
        return [
            {tag: "landscape", width: 1000, height: 500, besideMenu: true, depths: [2, 3, 2]},
            {tag: "portrait", width: 500, height: 1000, besideMenu: false, depths: [2, 3, 4]}
        ]
    }

    function test_mainMenuSwitchesPage(data) {
        var window = createWindow(menuWindowComponent, data.width, data.height)
        compare(window._isSideBySideMainMenuVisible(), data.besideMenu)
        var firstPage = window.pageStack.currentItem

        var menuPage = window.switchPage(Qt.resolvedUrl("TestPage.qml"))
        tryCompare(window.pageStack, "busy", false)
        compare(window.pageStack.depth, data.depths[0])
        compare(window.pageStack.currentItem, menuPage)

        var subPage = window.push(Qt.resolvedUrl("TestPage.qml"))
        tryCompare(window.pageStack, "busy", false)
        compare(window.pageStack.depth, data.depths[1])
        compare(window.pageStack.currentItem, subPage)
        compare(window.pageStack.get(1), menuPage)

        var otherPage = window.switchPage(Qt.resolvedUrl("TestPage.qml"))
        tryCompare(window.pageStack, "busy", false)
        compare(window.pageStack.depth, data.depths[2])
        compare(window.pageStack.currentItem, otherPage)
        compare(window.pageStack.get(0), firstPage)
        window.destroy()
    }

    // Beside the menu there is enough space for the page, also in a small window or at a large scale
    function test_mainMenuLeavesSpace() {
        var window = createWindow(menuWindowComponent, 600, 400)
        compare(window.isUiPortrait, false)
        compare(Math.round(window.menu.width), 240)
        verify(window.pageStack.width > window.menu.width)
        window.destroy()
    }

    Component {
        id: menuBackButtonWindowComponent
        ApplicationWindow {
            mainMenu: Item { }
            initialPage: Page { }
        }
    }

    // Beside the main menu the menu stands for the first page: the page chosen in the menu has no back button, a
    // page pushed from it has one.
    function test_backButtonBesideMainMenu() {
        var window = createWindow(menuBackButtonWindowComponent, 1000, 500)
        var page = window.pageStack.push(backButtonPageComponent)
        tryCompare(window.pageStack, "busy", false)
        verify(window._isSideBySideMainMenuVisible())
        compare(page.layout.children[0].visible, false)
        var subPage = window.pageStack.push(backButtonPageComponent)
        tryCompare(window.pageStack, "busy", false)
        compare(window.pageStack.depth, 3)
        compare(subPage.layout.children[0].visible, true)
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

    Component {
        id: colorWindowComponent
        ApplicationWindow {
            id: colorWindow
            property Item menu
            mainMenu: Rectangle {
                color: "#ff0000"
                Component.onCompleted: colorWindow.menu = this
            }
            initialPage: Page {
                Rectangle {
                    anchors.fill: parent
                    color: "#00ff00"
                }
            }
        }
    }

    Component {
        id: bluePageComponent
        Page {
            Rectangle {
                anchors.fill: parent
                color: "#0000ff"
            }
        }
    }

    // True when the left part of the window shows the main menu and the right part the pushed page.
    function menuIsBesidePage(window) {
        var image = grabImage(window.contentItem)
        var y = window.height * 3 / 4
        var right = window.width - 2
        return image.red(1, y) > 200 && image.blue(1, y) < 50 && image.blue(right, y) > 200 && image.red(right, y) < 50
    }

    // In portrait the menu and the pushed page slide together; the root page below the menu is never seen.
    function test_mainMenuSlidesWithPage() {
        var window = createWindow(colorWindowComponent, 400, 800)
        window.pageStack.push(bluePageComponent)
        tryVerify(function() { return menuIsBesidePage(window) }, 1000, "The menu slides out")
        tryCompare(window.pageStack, "busy", false)
        compare(window.menu.visible, false)
        window.pageStack.pop()
        tryVerify(function() { return menuIsBesidePage(window) }, 1000, "The menu slides in")
        tryCompare(window.pageStack, "busy", false)
        compare(window.menu.visible, true)
        compare(window.menu.width, 400)
        window.destroy()
    }

    function test_mainMenuGetsFocusBack() {
        var window = createWindow(colorWindowComponent, 400, 800)
        window.requestActivate()
        tryCompare(window, "active", true)
        tryCompare(window.menu, "activeFocus", true)
        window.pageStack.push(bluePageComponent)
        tryCompare(window.pageStack, "busy", false)
        window.pageStack.currentItem.forceActiveFocus()
        compare(window.menu.activeFocus, false)
        window.pageStack.pop()
        tryCompare(window.menu, "activeFocus", true)
        window.destroy()
    }

    // In landscape the menu is a panel beside the stack and stays there when a page is pushed. Back in portrait it
    // belongs to the root page again.
    function test_mainMenuFollowsShape() {
        var window = createWindow(colorWindowComponent, 1000, 500)
        window.pageStack.push(bluePageComponent)
        tryCompare(window.pageStack, "busy", false)
        compare(window.menu.visible, true)
        compare(window.menu.width, window.mainMenuWidth)
        compare(window.pageStack.mapToItem(null, 0, 0).x, window.header.width + window.mainMenuWidth)
        window.width = 400
        window.height = 800
        tryCompare(window, "isUiPortrait", true)
        tryCompare(window.menu, "visible", false)
        tryCompare(window.pageStack, "width", 400)
        window.pageStack.pop()
        tryCompare(window.pageStack, "busy", false)
        compare(window.menu.visible, true)
        compare(window.menu.width, 400)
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

    Component {
        id: formWindowComponent
        ApplicationWindow {
            property alias flickable: flickable
            property alias topField: topField
            property alias bottomField: bottomField
            initialPage: Page {
                Flickable {
                    id: flickable
                    anchors.fill: parent
                    contentHeight: column.height
                    Column {
                        id: column
                        width: parent.width
                        TextField {
                            id: topField
                            width: parent.width
                        }
                        Item {
                            width: parent.width
                            height: 500
                        }
                        TextField {
                            id: bottomField
                            width: parent.width
                        }
                    }
                }
            }
        }
    }

    // A focused field that the keyboard would cover scrolls into view above the keyboard; a visible one stays.
    function test_focusedFieldAboveKeyboard_data() {
        return [
            {tag: "field near the bottom", field: "bottomField", focusFirst: true, scrolls: true},
            {tag: "field near the bottom, focused with the keyboard open", field: "bottomField", focusFirst: false,
                scrolls: true},
            {tag: "field at the top", field: "topField", focusFirst: true, scrolls: false}
        ]
    }

    function test_focusedFieldAboveKeyboard(data) {
        var window = createWindow(formWindowComponent, 400, 800)
        var field = window[data.field]
        var keyboardTop = 450
        verify(field.mapToItem(null, 0, field.height).y <= window.height)
        verify(window.bottomField.mapToItem(null, 0, 0).y > keyboardTop)
        if (data.focusFirst) {
            field.forceActiveFocus()
            tryCompare(field, "activeFocus", true)
        }
        // Simulated keyboard rectangle, as in test_keyboardGrowsDuringAnimation
        window.pageStack.imSize = window.height - keyboardTop
        tryCompare(window.pageStack, "panelSize", window.height - keyboardTop)
        if (!data.focusFirst) {
            field.forceActiveFocus()
            tryCompare(field, "activeFocus", true)
        }
        if (data.scrolls) {
            tryVerify(function() { return field.mapToItem(null, 0, field.height).y <= keyboardTop })
        } else {
            wait(50)
            compare(window.flickable.contentY, 0)
        }
        verify(field.mapToItem(null, 0, 0).y >= window.pageStack.mapToItem(null, 0, 0).y)
        window.destroy()
    }


    Component {
        id: textFieldWindowComponent
        ApplicationWindow {
            property alias textField: field
            width: 400
            height: 800
            visible: true
            initialPage: Page {
                TextField {
                    id: field
                    width: parent.width
                    text: "text"
                }
            }
        }
    }

    SignalSpy {
        id: goBackSpy
        signalName: "goBack"
    }

    function test_leftKey_data() {
        return [
            { tag: "in a text field", focus: true, goBackCount: 0 },
            { tag: "without a text field", focus: false, goBackCount: 1 }
        ]
    }

    function test_leftKey(data) {
        var window = createTemporaryObject(textFieldWindowComponent, testCase)
        verify(!!window, "Object exists")
        waitForRendering(window.contentItem)
        if (data.focus) {
            window.textField.forceActiveFocus()
        }
        tryCompare(window.textField, "activeFocus", data.focus)
        goBackSpy.target = window
        goBackSpy.clear()
        keyClick(Qt.Key_Left)
        compare(goBackSpy.count, data.goBackCount)
        goBackSpy.target = null
    }

    // The back button shows only above the first page, also on pages of the app's own components, where the id
    // applicationWindow of ApplicationWindow.qml is not visible. The back button is the first child of the layout.
    function test_backButton() {
        var window = createWindow(backButtonWindowComponent, 400, 600)
        compare(window.layout.children[0].visible, false)
        var page = window.pageStack.push(backButtonPageComponent)
        tryCompare(window.pageStack, "busy", false)
        tryCompare(page.layout.children[0], "visible", true)
        window.destroy()
    }

    Component {
        id: toolWindowComponent
        ApplicationWindow {
            property alias tool: tool
            initialPage: Page {
                headerTools: HeaderToolsLayout {
                    title: "Tools"
                    tools: [
                        ToolButton {
                            id: tool
                            iconSource: "image://theme/pencil"
                        }
                    ]
                }
            }
        }
    }

    // The header is turned in landscape; the tool icons stay upright, as the back button
    function test_toolsUpright_data() {
        return [
            {tag: "portrait", width: 400, height: 600},
            {tag: "landscape", width: 600, height: 400}
        ]
    }

    function test_toolsUpright(data) {
        var window = createWindow(toolWindowComponent, data.width, data.height)
        var topLeft = window.tool.mapToItem(null, 0, 0)
        var topRight = window.tool.mapToItem(null, window.tool.width, 0)
        verify(topRight.x > topLeft.x, "the top edge of the tool goes to the right")
        fuzzyCompare(topRight.y, topLeft.y, 0.01)
        window.destroy()
    }
}
