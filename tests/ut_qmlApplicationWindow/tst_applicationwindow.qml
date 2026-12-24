import QtQuick
import QtTest
import QtQuick.Controls as Controls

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
            {tag: "pop", replace: false, stack: false},
            {tag: "replace", replace: true, stack: false},
            {tag: "pageStack.push, pop", replace: false, stack: true},
            {tag: "pageStack.replace", replace: true, stack: true}
        ]
    }

    function test_pageIsDestroyed(data) {
        var window = createWindow(windowComponent, 400, 600)
        if (data.stack) {
            window.pageStack.push(Qt.resolvedUrl("TestPage.qml"), {window: window})
        } else {
            window.push(Qt.resolvedUrl("TestPage.qml"), {window: window})
        }
        tryCompare(window.pageStack, "busy", false)
        compare(window.pageStack.depth, 2)
        compare(window.destroyedPages, 0)
        if (data.replace && data.stack) {
            window.pageStack.replace(Qt.resolvedUrl("TestPage.qml"))
        } else if (data.replace) {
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

    // A picture viewer that shows the previous picture on Left and Escape, and leaves the other keys to the window
    Component {
        id: keyItemWindowComponent
        ApplicationWindow {
            property alias viewer: viewer
            width: 400
            height: 800
            visible: true
            initialPage: Page {
                Item {
                    id: viewer
                    property int previous: 0
                    property bool takesKeys: true
                    anchors.fill: parent
                    Keys.onLeftPressed: function(event) {
                        event.accepted = takesKeys
                        if (takesKeys) {
                            previous++
                        }
                    }
                    Keys.onEscapePressed: function(event) {
                        event.accepted = takesKeys
                    }
                }
            }
        }
    }

    // A focused item that takes the key keeps it; one that leaves it, or no focused item, goes back
    function test_keyTakenByFocusedItem_data() {
        return [
            {tag: "Left taken", key: Qt.Key_Left, takesKeys: true, focus: true, goBackCount: 0, previous: 1},
            {tag: "Escape taken", key: Qt.Key_Escape, takesKeys: true, focus: true, goBackCount: 0, previous: 0},
            {tag: "Left left to the window", key: Qt.Key_Left, takesKeys: false, focus: true, goBackCount: 1,
                previous: 0},
            {tag: "Backspace not handled", key: Qt.Key_Backspace, takesKeys: true, focus: true, goBackCount: 1,
                previous: 0},
            {tag: "Left without focus", key: Qt.Key_Left, takesKeys: true, focus: false, goBackCount: 1,
                previous: 0}
        ]
    }

    function test_keyTakenByFocusedItem(data) {
        const window = createTemporaryObject(keyItemWindowComponent, testCase)
        verify(!!window, "Object exists")
        waitForRendering(window.contentItem)
        window.requestActivate()
        tryCompare(window, "active", true)
        window.viewer.takesKeys = data.takesKeys
        if (data.focus) {
            window.viewer.forceActiveFocus()
        }
        tryCompare(window.viewer, "activeFocus", data.focus)
        goBackSpy.target = window
        goBackSpy.clear()
        keyClick(data.key)
        compare(goBackSpy.count, data.goBackCount)
        compare(window.viewer.previous, data.previous)
        goBackSpy.target = null
    }

    Component {
        id: listWindowComponent
        ApplicationWindow {
            property alias list: list
            width: 400
            height: 800
            visible: true
            initialPage: Page {
                ListView {
                    id: list
                    property int activated: 0
                    anchors.fill: parent
                    model: 3
                    delegate: Item {
                        signal clicked()
                        width: 400
                        height: 50
                        onClicked: list.activated++
                    }
                }
            }
        }
    }

    // Return in a focused list opens its current item; without one it goes back as elsewhere
    function test_returnInList_data() {
        return [
            {tag: "no current item", currentIndex: -1, goBackCount: 1, activated: 0},
            {tag: "current item", currentIndex: 1, goBackCount: 0, activated: 1}
        ]
    }

    function test_returnInList(data) {
        const window = createTemporaryObject(listWindowComponent, testCase)
        verify(!!window, "Object exists")
        waitForRendering(window.contentItem)
        window.requestActivate()
        tryCompare(window, "active", true)
        window.list.forceActiveFocus()
        window.list.currentIndex = data.currentIndex
        tryCompare(window.list, "activeFocus", true)
        goBackSpy.target = window
        goBackSpy.clear()
        keyClick(Qt.Key_Return)
        compare(goBackSpy.count, data.goBackCount)
        compare(window.list.activated, data.activated)
        goBackSpy.target = null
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

    Component {
        id: requiredPropertyPageComponent
        Page {
            required property int needed
        }
    }

    // An async component loads only when its URL is new: a loaded type comes from the cache at once
    property int asyncLoads: 0

    // The loader thread may finish a small file before createComponent() returns (status Ready or Error at once,
    // seen under load). Try new URLs until one is still loading: its status stays Loading until the event loop runs.
    function asyncComponent(file) {
        for (let attempt = 0; attempt < 100; attempt++) {
            asyncLoads++
            let component = Qt.createComponent(Qt.resolvedUrl(file) + "?load=" + asyncLoads, Component.Asynchronous)
            if (component.status === Component.Loading) {
                return component
            }
            component.destroy()
        }
        fail("No asynchronous load of " + file + " was still loading after createComponent()")
    }

    function pushTarget(kind) {
        if (kind === "broken url") {
            return Qt.resolvedUrl("BrokenPage.qml")
        } else if (kind === "missing url") {
            return Qt.resolvedUrl("MissingPage.qml")
        } else if (kind === "broken component") {
            return Qt.createComponent(Qt.resolvedUrl("BrokenPage.qml"))
        } else if (kind === "component that cannot be created") {
            return requiredPropertyPageComponent
        } else if (kind === "async broken component") {
            return asyncComponent("BrokenPage.qml")
        } else if (kind === "async page") {
            return asyncComponent("TestPage.qml")
        }
        return Qt.resolvedUrl("TestPage.qml")
    }

    // A page that fails to load shows the error page with the reason, the error is logged, and back returns to the
    // previous page. push() returns the error page, or null while the component is still loading.
    function test_brokenPage_data() {
        var rows = []
        var kinds = [
            {kind: "broken url", error: "MissingType", async: false},
            {kind: "missing url", error: "MissingPage.qml", async: false},
            {kind: "broken component", error: "MissingType", async: false},
            {kind: "component that cannot be created", error: "needed", async: false},
            {kind: "async broken component", error: "MissingType", async: true}
        ]
        for (let i = 0; i < kinds.length; i++) {
            for (let via of ["pageStack.push", "window.push"]) {
                rows.push({tag: via + ", " + kinds[i].kind, via: via, kind: kinds[i].kind, error: kinds[i].error,
                           async: kinds[i].async})
            }
        }
        return rows
    }

    function test_brokenPage(data) {
        var window = createWindow(windowComponent, 400, 600)
        var stack = window.pageStack
        var firstPage = stack.currentItem
        ignoreWarning(new RegExp("Cannot (load|create) page .*" + data.error))
        var target = pushTarget(data.kind)
        var page = data.via === "window.push" ? window.push(target) : stack.push(target)
        if (data.async) {
            compare(page, null)
            tryVerify(function() { return stack.currentItem && stack.currentItem !== firstPage })
            page = stack.currentItem
        }
        tryCompare(stack, "busy", false)
        compare(stack.depth, 2)
        verify(page !== firstPage, "The error page is shown")
        compare(stack.currentItem, page)
        verify(String(page.error).indexOf(data.error) >= 0, "The error page shows the reason: " + page.error)

        var backButton = page.headerTools.children[0]
        tryCompare(backButton, "visible", true)
        mouseClick(backButton)
        tryCompare(stack, "busy", false)
        compare(stack.depth, 1)
        compare(stack.currentItem, firstPage)
        window.destroy()
    }

    // A component that is still loading: push() returns null and the page comes when it is ready
    function test_pushAsyncPage_data() {
        return [
            {tag: "pageStack.push", via: "pageStack.push"},
            {tag: "window.push", via: "window.push"}
        ]
    }

    function test_pushAsyncPage(data) {
        var window = createWindow(windowComponent, 400, 600)
        var stack = window.pageStack
        var firstPage = stack.currentItem
        var target = pushTarget("async page")
        var page = data.via === "window.push" ? window.push(target, {window: window})
                                              : stack.push(target, {window: window})
        compare(page, null)
        tryVerify(function() { return stack.currentItem && stack.currentItem !== firstPage })
        compare(stack.depth, 2)
        compare(stack.currentItem.window, window)
        window.destroy()
    }

    Component {
        id: ownPageComponent
        Page { }
    }

    // A relative url is relative to the file of the caller, as in StackView
    function test_pushRelativeUrl_data() {
        return [
            {tag: "pageStack.push", via: "pageStack.push", depth: 3},
            {tag: "window.push", via: "window.push", depth: 3},
            {tag: "pageStack.replace", via: "pageStack.replace", depth: 2},
            {tag: "window.replace", via: "window.replace", depth: 2}
        ]
    }

    function test_pushRelativeUrl(data) {
        var window = createWindow(windowComponent, 400, 600)
        var stack = window.pageStack
        var pushingPage = stack.push(Qt.resolvedUrl("pages/PushingPage.qml"), {window: window})
        tryCompare(stack, "busy", false)
        var page = pushingPage.open(data.via)
        tryCompare(stack, "busy", false)
        compare(stack.depth, data.depth)
        compare(stack.currentItem, page)
        compare(page.objectName, "relativePage")
        window.destroy()
    }

    // The other forms of StackView.push() still work: an operation, an Item, several pages
    function test_pushForms() {
        var window = createWindow(windowComponent, 400, 600)
        var stack = window.pageStack

        var page = stack.push(Qt.resolvedUrl("TestPage.qml"), undefined, Controls.StackView.Immediate)
        verify(page)
        compare(stack.busy, false)
        compare(stack.currentItem, page)

        var ownPage = ownPageComponent.createObject(testCase)
        compare(stack.push(ownPage, {objectName: "own"}, Controls.StackView.Immediate), ownPage)
        compare(ownPage.objectName, "own")
        compare(stack.depth, 3)

        page = stack.push(Qt.resolvedUrl("TestPage.qml"), ownPageComponent, Controls.StackView.Immediate)
        compare(stack.depth, 5)
        compare(stack.currentItem, page)
        stack.pop(null, Controls.StackView.Immediate)
        compare(stack.depth, 1)
        verify(ownPage, "An item that the stack did not create is not destroyed")
        window.destroy()
        ownPage.destroy()
    }

    // Qt 5 code passes a boolean "immediate" as the last argument
    function test_trailingBoolean_data() {
        return [
            {tag: "push(url, properties, true)", via: "push", properties: true, last: true, depth: 2},
            {tag: "push(url, false)", via: "push", properties: false, last: false, depth: 2},
            {tag: "push(url, properties, undefined)", via: "push", properties: true, last: undefined, depth: 2},
            {tag: "replace(url, properties, true)", via: "replace", properties: true, last: true, depth: 1},
            {tag: "replace(url, false)", via: "replace", properties: false, last: false, depth: 1},
            {tag: "replace(url, undefined)", via: "replace", properties: false, last: undefined, depth: 1}
        ]
    }

    function test_trailingBoolean(data) {
        var window = createWindow(windowComponent, 400, 600)
        var stack = window.pageStack
        var url = Qt.resolvedUrl("TestPage.qml")
        ignoreWarning(new RegExp("pageStack\\." + data.via + "\\(.*TestPage\\.qml.*immediate"))
        var page = data.properties ? stack[data.via](url, {window: window}, data.last) : stack[data.via](url, data.last)
        verify(page)
        tryCompare(stack, "busy", false)
        compare(stack.depth, data.depth)
        compare(stack.currentItem, page)
        compare(page.window, data.properties ? window : null)
        window.destroy()
    }

    // A page that fails to load in replace() shows the error page on top of the current page: back returns to it.
    // replace() returns the error page, or null while the component is still loading.
    function test_brokenReplace_data() {
        var rows = []
        var kinds = [
            {kind: "broken url", error: "MissingType", async: false},
            {kind: "missing url", error: "MissingPage.qml", async: false},
            {kind: "broken component", error: "MissingType", async: false},
            {kind: "component that cannot be created", error: "needed", async: false},
            {kind: "async broken component", error: "MissingType", async: true}
        ]
        for (let i = 0; i < kinds.length; i++) {
            for (let via of ["pageStack.replace", "window.replace"]) {
                rows.push({tag: via + ", " + kinds[i].kind, via: via, kind: kinds[i].kind, error: kinds[i].error,
                           async: kinds[i].async})
            }
        }
        return rows
    }

    function test_brokenReplace(data) {
        var window = createWindow(windowComponent, 400, 600)
        var stack = window.pageStack
        var secondPage = stack.push(Qt.resolvedUrl("TestPage.qml"), undefined, Controls.StackView.Immediate)
        compare(stack.depth, 2)
        ignoreWarning(new RegExp("Cannot (load|create) page .*" + data.error))
        var target = pushTarget(data.kind)
        var page = data.via === "window.replace" ? window.replace(target) : stack.replace(target)
        if (data.async) {
            compare(page, null)
            tryVerify(function() { return stack.currentItem && stack.currentItem !== secondPage })
            page = stack.currentItem
        }
        tryCompare(stack, "busy", false)
        compare(stack.depth, 3)
        compare(stack.currentItem, page)
        verify(String(page.error).indexOf(data.error) >= 0, "The error page shows the reason: " + page.error)

        var backButton = page.headerTools.children[0]
        tryCompare(backButton, "visible", true)
        mouseClick(backButton)
        tryCompare(stack, "busy", false)
        compare(stack.depth, 2)
        compare(stack.currentItem, secondPage)
        window.destroy()
    }

    // A component that is still loading: replace() returns null and the page comes when it is ready
    function test_replaceAsyncPage_data() {
        return [
            {tag: "pageStack.replace", via: "pageStack.replace"},
            {tag: "window.replace", via: "window.replace"}
        ]
    }

    function test_replaceAsyncPage(data) {
        var window = createWindow(windowComponent, 400, 600)
        var stack = window.pageStack
        var firstPage = stack.currentItem
        var target = pushTarget("async page")
        var page = data.via === "window.replace" ? window.replace(target, {window: window})
                                                 : stack.replace(target, {window: window})
        compare(page, null)
        tryVerify(function() { return stack.currentItem && stack.currentItem !== firstPage })
        tryCompare(stack, "busy", false)
        compare(stack.depth, 1)
        compare(stack.currentItem.window, window)
        window.destroy()
    }

    // The other forms of StackView.replace() still work: an operation, an Item, several pages, a target
    function test_replaceForms() {
        var window = createWindow(windowComponent, 400, 600)
        var stack = window.pageStack

        var page = stack.replace(Qt.resolvedUrl("TestPage.qml"), undefined, Controls.StackView.Immediate)
        verify(page)
        compare(stack.busy, false)
        compare(stack.depth, 1)
        compare(stack.currentItem, page)

        var ownPage = ownPageComponent.createObject(testCase)
        compare(stack.replace(ownPage, {objectName: "own"}, Controls.StackView.Immediate), ownPage)
        compare(ownPage.objectName, "own")
        compare(stack.depth, 1)

        // A target: the target and the pages above it are replaced
        stack.push(ownPageComponent, {}, Controls.StackView.Immediate)
        stack.push(ownPageComponent, {}, Controls.StackView.Immediate)
        compare(stack.depth, 3)
        page = stack.replace(stack.get(1), Qt.resolvedUrl("TestPage.qml"), {window: window},
                             Controls.StackView.Immediate)
        compare(stack.depth, 2)
        compare(stack.get(0), ownPage)
        compare(stack.currentItem, page)
        compare(page.window, window)

        // null is the first page; several pages
        page = stack.replace(null, [ownPageComponent, Qt.resolvedUrl("TestPage.qml"), {window: window}],
                             Controls.StackView.Immediate)
        compare(stack.depth, 2)
        compare(stack.currentItem, page)
        compare(page.window, window)
        verify(stack.get(0) !== ownPage)
        verify(ownPage, "An item that the stack did not create is not destroyed")
        window.destroy()
        ownPage.destroy()
    }
}
