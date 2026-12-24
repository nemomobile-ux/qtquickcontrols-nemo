/*
 * Copyright (C) 2013 Andrea Bernabei <and.bernabei@gmail.com>
 * Copyright (C) 2013 Jolla Ltd.
 * Copyright (C) 2017 Eetu Kahelin
 * Copyright (C) 2021-2025 Chupligin Sergey (NeoChapay) <neochapay@gmail.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Library General Public
 * License as published by the Free Software Foundation; either
 * version 2 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Library General Public License for more details.
 *
 * You should have received a copy of the GNU Library General Public License
 * along with this library; see the file COPYING.LIB.  If not, write to
 * the Free Software Foundation, Inc., 51 Franklin Street, Fifth Floor,
 * Boston, MA 02110-1301, USA.
 */
import QtQuick
import QtQuick.Controls

import Nemo
import Nemo.Controls

NemoWindow {
    id: applicationWindow

    property alias header: toolBar
    /*! \internal */
    default property alias data: contentArea.data

    property alias pageStack: stackView
    property alias initialPage: stackView.initialItem
    // The window keeps the shape of the screen, the content is rotated inside it
    property bool isUiPortrait: contentArea.rotation % 180 === 0 ? applicationWindow.width < applicationWindow.height
                                                                 : applicationWindow.width > applicationWindow.height

    /*! \internal */
    // Orientation the content follows. On a landscape screen (desktop, virtual machine) the content is not rotated.
    property int _screenOrientation: Screen.primaryOrientation === Qt.PortraitOrientation ? Screen.orientation
                                                                                          : Qt.PortraitOrientation
    on_ScreenOrientationChanged: updateOrientation()

    // The content is rotated against the orientation that Qt's Wayland client reports (270 degrees for landscape). Report
    // the orientation it is drawn in: Maliit rotates the keyboard by the angle between it and the primary orientation.
    // Not rotated, the content is drawn as the screen is: on a landscape screen too, where uiOrientation is portrait.
    contentOrientation: contentArea.rotation === 90 ? Qt.LandscapeOrientation
                      : contentArea.rotation === 270 ? Qt.InvertedLandscapeOrientation
                      : contentArea.rotation === 0 ? Screen.primaryOrientation
                                                   : contentArea.uiOrientation

    property Item _rootItem: null
    property alias mainMenu: mainMenuArea.sourceComponent
    // At a large scale the menu leaves more than half of the window to the page
    property int mainMenuWidth: Math.min(Theme.itemWidthExtraLarge, Math.max(width, height) * 0.4)

    color: Theme.backgroundColor

    onGoBack: {
        pageStack.pop()
    }

    // The current page can hide the header and the main menu (Page.headerShown)
    readonly property bool _headerShown: !stackView._isCurrentItemNemoPage()
                                         || stackView.currentItem.headerShown !== false

    function _isSideBySideMainMenuVisible() {
        // When the main menu is shown as a persistent side panel (visible but not full-screen),
        // navigation switches the content page while keeping the side menu visible.
        return mainMenuPanel.besideStack && _headerShown && mainMenuPanel.width < contentArea.width
    }

    // StackView destroys only the pages that it creates itself.
    function _destroyWhenRemoved(page) {
        page.StackView.removed.connect(function() { page.destroy() })
    }

    // StackView resolves a relative url against the file of its caller. push() and replace() run here in
    // ApplicationWindow.qml, so they resolve the relative urls of their arguments here, against the caller's file from
    // the JavaScript stack: frame 0 is this function, frame 1 push() or replace(), frame 2 the caller.
    function _resolveForCaller(args) {
        var frame = new Error().stack.split("\n")[2]
        var caller = frame ? frame.match(/@(.+):\d+$/) : null
        function resolve(value) {
            var relative = typeof value === "string" && !/^([a-z][a-z0-9+.-]*:|\/)/i.test(value)
            return relative && caller ? new URL(value, caller[1]).toString() : value
        }
        return args.map(function(value) { return Array.isArray(value) ? value.map(resolve) : resolve(value) })
    }

    // Creates the page of a url or a Component and passes it to done(page, failed). When the page fails to load or to
    // be created, the error is logged and done() gets ErrorStackPage with the error instead, and failed is true.
    // Returns false while the component is still loading; done() is called when it has loaded.
    function _createPage(target, properties, done) {
        var component = target instanceof Component ? target : Qt.createComponent(target)

        function finish() {
            if (component.status === Component.Loading) {
                return
            }
            component.statusChanged.disconnect(finish)

            var page = null
            if (component.status === Component.Ready) {
                page = component.createObject(stackView, properties ? properties : {})
                if (!page) {
                    console.warn("Cannot create page", component.url, component.errorString())
                }
            } else {
                console.warn("Cannot load page", component.url, component.errorString())
            }
            var failed = !page
            if (failed) {
                page = Qt.createComponent(Qt.resolvedUrl("ErrorStackPage.qml"))
                         .createObject(stackView, {error: component.errorString() || component.url.toString()})
            }
            if (component !== target) {
                component.destroy()
            }
            _destroyWhenRemoved(page)
            done(page, failed)
        }

        if (component.status === Component.Loading) {
            component.statusChanged.connect(finish)
            return false
        }
        finish()
        return true
    }

    // push() takes a url or a Component. A page that fails to load shows ErrorStackPage instead.
    // push() returns the new page as StackView.push() does, or null while the component is still loading
    function push(url, params) {
        url = _resolveForCaller([url])[0]
        var item = null
        var loaded = _createPage(url, params, function(page) {
            item = pageStack.pushItem(page)
        })
        return loaded ? item : null
    }

    // The main menu opens its pages with switchPage(). Beside the stack the menu stands for the first page: the chosen
    // page replaces the pages above the first page, which stays for back navigation in portrait. Otherwise it pushes.
    function switchPage(url, params) {
        url = _resolveForCaller([url])[0]
        var item = null
        var loaded = _createPage(url, params, function(page) {
            if (_isSideBySideMainMenuVisible() && pageStack.depth > 1) {
                item = pageStack.replace(pageStack.get(1), page)
            } else {
                item = pageStack.pushItem(page)
            }
        })
        return loaded ? item : null
    }

    function pop() {
        pageStack.pop()
    }

    // Replaces the current page with a page of a url or a Component, as pageStack.replace() does. A page that fails to
    // load shows ErrorStackPage on top of the current page instead.
    function replace(url, params) {
        return pageStack.replace(_resolveForCaller([url])[0], params)
    }

    function updateOrientation()
    {
        // A page that needs another orientation turns after it has slid in, not during the slide
        if (!stackView.stackInitialized || stackView.busy) {
            return
        }
        if (isOrientationAllowed(_screenOrientation)) {
            contentArea.filteredOrientation = _screenOrientation
        } else if (!isOrientationAllowed(contentArea.filteredOrientation)) {
            fallbackToAnAllowedOrientation()
        }
    }

    function fallbackToAnAllowedOrientation()
    {
        var orientations = [Qt.PortraitOrientation, Qt.LandscapeOrientation,
                            Qt.InvertedPortraitOrientation, Qt.InvertedLandscapeOrientation]

        //TODO: use a better algo to fall back to the *closest* UI orientation
        //example: don't go from InvertedLandscape to Landscape, but to InvertedPortrait/Portrait, if allowed
        for (var i=0; i<orientations.length; i++) {
            if (isOrientationAllowed(orientations[i])) {
                contentArea.filteredOrientation = orientations[i]
                break
            }
        }
    }

    // Size of the part of the keyboard that covers the bottom edge of the content.
    // keyboardRect is in window coordinates; the content is rotated by contentRotation inside the window,
    // so its bottom edge is at the bottom, left, top or right edge of the window.
    // A keyboard that does not span the whole bottom edge (e.g. at the side of the content) gets no space.
    function _keyboardSizeAtContentBottom(keyboardRect, contentRotation, windowWidth, windowHeight)
    {
        if (keyboardRect.width <= 0 || keyboardRect.height <= 0) {
            return 0
        }

        var spansWidth = keyboardRect.x <= 0 && keyboardRect.x + keyboardRect.width >= windowWidth
        var spansHeight = keyboardRect.y <= 0 && keyboardRect.y + keyboardRect.height >= windowHeight
        var spansBottomEdge = (contentRotation % 180 === 0) ? spansWidth : spansHeight
        if (!spansBottomEdge) {
            return 0
        }

        var size = 0
        var maxSize = windowHeight
        if (contentRotation === 90) {
            size = keyboardRect.x + keyboardRect.width
            maxSize = windowWidth
        } else if (contentRotation === 180) {
            size = keyboardRect.y + keyboardRect.height
        } else if (contentRotation === 270) {
            size = windowWidth - keyboardRect.x
            maxSize = windowWidth
        } else {
            size = windowHeight - keyboardRect.y
        }
        return Math.max(0, Math.min(size, maxSize))
    }

    // Scrolls the Flickable that holds the focused item, so that the keyboard doesn't cover the item.
    // The keyboard space is taken from the page, so the item only has to fit into the Flickable.
    function _showActiveFocusItem()
    {
        const item = stackView.Window.activeFocusItem
        if (!item || stackView.panelSize <= 0) {
            return
        }
        let parentItem = item.parent
        while (parentItem && !(parentItem instanceof Flickable)) {
            parentItem = parentItem.parent
        }
        const flickable = parentItem as Flickable
        if (!flickable) {
            return
        }
        const top = item.mapToItem(flickable.contentItem, 0, 0).y - Theme.itemSpacingMedium
        const bottom = item.mapToItem(flickable.contentItem, 0, item.height).y + Theme.itemSpacingMedium
        let contentY = flickable.contentY
        if (bottom > contentY + flickable.height) {
            contentY = bottom - flickable.height
        }
        if (top < contentY) {
            contentY = top
        }
        const minContentY = flickable.originY - flickable.topMargin
        const maxContentY = flickable.originY + flickable.contentHeight + flickable.bottomMargin - flickable.height
        flickable.contentY = Math.max(minContentY, Math.min(contentY, maxContentY))
    }

    function isOrientationAllowed(orientationToBeChecked)
    {
        var allowedOrientations = Qt.PortraitOrientation | Qt.LandscapeOrientation
                | Qt.InvertedPortraitOrientation | Qt.InvertedLandscapeOrientation

        //use Page's allowed orientations if available
        if (stackView._isCurrentItemNemoPage() && stackView.currentItem.allowedOrientations) {
            allowedOrientations = stackView.currentItem.allowedOrientations
        }

        //check if orientation is part of the allowed orientations mask
        //bit-by-bit AND
        //NOTE: this also returns false if orientationToBeChecked == 0,
        //so we don't need additional checks for that
        return (orientationToBeChecked & allowedOrientations)
    }

    Item {
        id: backgroundItem
        anchors.fill: parent

        Item {
            id: clipping

            z: 1
            width: parent.width - (contentArea.rotation % 180 !== 0 ? stackView.panelSize : 0)
            height: parent.height - (contentArea.rotation % 180 === 0 ? stackView.panelSize : 0)
            // The keyboard takes space at the bottom edge of the content, the content stays at the opposite edge
            x: contentArea.rotation === 90 || contentArea.rotation === 180 ? parent.width - width : 0
            y: contentArea.rotation === 0 ? 0 : parent.height - height
            clip: stackView.panelSize > 0


            //This is the rotating item
            Item {
                id: contentArea
                anchors.centerIn: parent

                transform: Scale {
                    id: contentScale
                    property bool animationRunning: xAnim.running || yAnim.running
                    Behavior on xScale { NumberAnimation { id: xAnim; duration: 100 } }
                    Behavior on yScale { NumberAnimation { id: yAnim; duration: 100 } }
                }

                property int _horizontalDimension: parent ? parent.width : 0
                property int _verticalDimension: parent ? parent.height : 0

                // The orientation to show, uiOrientation follows it while the content is faded out
                property int filteredOrientation

                //this is the reliable value which changes during the orientation transition
                property int uiOrientation

                readonly property bool _turned: uiOrientation === Qt.LandscapeOrientation
                                                || uiOrientation === Qt.InvertedLandscapeOrientation
                property bool orientationTransitionRunning: false

                width: _turned ? _verticalDimension : _horizontalDimension
                height: _turned ? _horizontalDimension : _verticalDimension
                rotation: uiOrientation === Qt.LandscapeOrientation ? 270
                        : uiOrientation === Qt.InvertedPortraitOrientation ? 180
                        : uiOrientation === Qt.InvertedLandscapeOrientation ? 90 : 0

                onFilteredOrientationChanged: {
                    if (uiOrientation === 0) {
                        // The first page appears in the right orientation at once
                        uiOrientation = filteredOrientation
                    } else {
                        orientationAnimation.restart()
                    }
                }

                // Not a Transition of states: it applies the new state, reverts it and applies it again, and the
                // application would lay out its pages three times
                SequentialAnimation {
                    id: orientationAnimation
                    PropertyAction {
                        target: contentArea
                        property: "orientationTransitionRunning"
                        value: true
                    }
                    NumberAnimation {
                        target: contentArea
                        property: "opacity"
                        to: 0
                        duration: 150
                    }
                    ScriptAction {
                        script: contentArea.uiOrientation = contentArea.filteredOrientation
                    }
                    NumberAnimation {
                        target: contentArea
                        property: "opacity"
                        to: 1
                        duration: 150
                    }
                    PropertyAction {
                        target: contentArea
                        property: "orientationTransitionRunning"
                        value: false
                    }
                }

                // In portrait the main menu covers the root page and is its child, so both move together when a page
                // is pushed or popped. In landscape it is a panel beside the stack.
                Rectangle {
                    id: mainMenuPanel

                    readonly property bool hasMenu: mainMenuArea.sourceComponent !== null
                    readonly property bool besideStack: hasMenu && !applicationWindow.isUiPortrait
                    readonly property bool onRootPage: !besideStack && applicationWindow._rootItem !== null

                    parent: onRootPage ? applicationWindow._rootItem : contentArea
                    visible: hasMenu && applicationWindow._headerShown && (onRootPage || besideStack || stackView.depth <= 1)
                    color: applicationWindow.color

                    x: applicationWindow.isUiPortrait ? 0 : toolBar.x + toolBar.width
                    y: applicationWindow.isUiPortrait && !onRootPage ? toolBar.y + toolBar.height : 0
                    width: besideStack ? applicationWindow.mainMenuWidth : parent ? parent.width : 0
                    height: parent ? parent.height - y : 0

                    // Items of the root page below the menu get no clicks
                    MouseArea {
                        anchors.fill: parent
                    }

                    Loader {
                        id: mainMenuArea
                        anchors.fill: parent
                        clip: true

                        function focusMenu() {
                            if (item && visible && stackView.depth <= 1) {
                                item.forceActiveFocus()
                            }
                        }

                        onLoaded: focusMenu()
                        // The stack gives the focus to the root page after it shows the page
                        onVisibleChanged: Qt.callLater(focusMenu)
                        onWidthChanged: focusMenu()
                    }
                }


                // Back gesture: a drag from the edge of the page stack moves the current page with the finger and
                // shows the previous page under it. A tap or a vertical drag goes through to the page.
                // This item is below the page stack: an item above it would take the press from the page.
                Item {
                    id: backGesture

                    readonly property int direction: applicationWindow.backGestureEdge === Qt.RightEdge ? -1 : 1
                    // The width of the edge area and the distance needed to go back
                    readonly property real threshold: stackView.width * applicationWindow.backGestureThreshold
                    // How far the current page is moved, from 0 to stackView.width
                    property real distance: 0
                    property Item page: null
                    property Item previousPage: null
                    property bool popOnFinish: false

                    anchors.top: stackView.top
                    anchors.bottom: stackView.bottom
                    anchors.left: direction === 1 ? stackView.left : undefined
                    anchors.right: direction === 1 ? undefined : stackView.right
                    width: threshold
                    // Beside the main menu the menu stands for the first page; the back button is hidden there too.
                    enabled: applicationWindow.allowExtendedEvents && stackView.depth > 1 && !stackView.busy
                             && !backGestureAnimation.running
                             && !(stackView.depth === 2 && applicationWindow._isSideBySideMainMenuVisible())

                    onDistanceChanged: {
                        if (page) {
                            page.x = direction * distance
                            previousPage.x = direction * (distance - stackView.width) / 3
                        }
                    }

                    // The moving page gets the window background, so the previous page doesn't show through it.
                    Rectangle {
                        parent: backGesture.page
                        z: -1
                        anchors.fill: parent
                        color: Theme.backgroundColor
                    }

                    DragHandler {
                        id: backDrag
                        target: null
                        // The axes are in window coordinates, the content may be rotated.
                        xAxis.enabled: contentArea.rotation % 180 === 0
                        yAxis.enabled: contentArea.rotation % 180 !== 0

                        onActiveChanged: {
                            if (active) {
                                backGesture.page = stackView.currentItem
                                backGesture.previousPage = stackView.get(stackView.depth - 2, StackView.ForceLoad)
                                backGesture.previousPage.visible = true
                            } else {
                                // The velocity is in window coordinates; map it to the rotated content.
                                const origin = backGesture.mapFromItem(null, 0, 0)
                                const velocity = backGesture.mapFromItem(null, centroid.velocity.x, centroid.velocity.y)
                                const speed = backGesture.direction * (velocity.x - origin.x)
                                if (backGesture.distance >= backGesture.threshold) {
                                    backGesture.popOnFinish = speed > -stackView.width
                                } else {
                                    backGesture.popOnFinish = speed > stackView.width
                                }
                                backGestureAnimation.to = backGesture.popOnFinish ? stackView.width : 0
                                backGestureAnimation.start()
                            }
                        }
                        onCentroidChanged: {
                            if (active) {
                                const moved = backGesture.direction * (centroid.position.x - centroid.pressPosition.x)
                                backGesture.distance = Math.max(0, Math.min(moved, stackView.width))
                            }
                        }
                    }

                    NumberAnimation {
                        id: backGestureAnimation
                        target: backGesture
                        property: "distance"
                        duration: 200
                        easing.type: Easing.OutCubic

                        onFinished: {
                            const page = backGesture.page
                            const previousPage = backGesture.previousPage
                            backGesture.page = null
                            backGesture.distance = 0
                            if (backGesture.popOnFinish) {
                                stackView.pop(StackView.Immediate)
                            } else {
                                previousPage.visible = false
                            }
                            page.x = 0
                            previousPage.x = 0
                        }
                    }
                }

                StackView {
                    id: stackView

                    function _isPropertyMap(value) {
                        return value !== null && typeof value === "object" && !(value instanceof QtObject)
                                && Object.getPrototypeOf(value) === Object.prototype
                    }

                    // True for a url or a Component; a url is a string or a url object
                    function _isPage(value) {
                        return value instanceof Component || typeof value === "string"
                                || (typeof value === "object" && value !== null && !(value instanceof Item)
                                    && !Array.isArray(value) && !_isPropertyMap(value))
                    }

                    // Qt 5 code passed a boolean "immediate", or an unset variable for it, as the last argument
                    function _dropImmediate(name, args) {
                        var last = args[args.length - 1]
                        if (args.length > 1 && (typeof last === "boolean" || last === undefined)) {
                            console.warn("pageStack." + name + "(" + args[0]
                                         + ", ...): ignoring the Qt 5 \"immediate\" argument")
                            args.pop()
                        }
                    }

                    // StackView.push() of a url or a Component that fails to load leaves an empty entry on the stack
                    // and shows nothing. Load the page here, so that a broken page shows ErrorStackPage.
                    // Other arguments (items, several pages) go to StackView as they are.
                    function push(target, properties, operation) {
                        var args = applicationWindow._resolveForCaller(Array.prototype.slice.call(arguments))
                        target = args[0]
                        _dropImmediate("push", args)
                        var op = stackView.depth === 0 ? StackView.Immediate : StackView.PushTransition
                        if (args.length > 1 && typeof args[args.length - 1] === "number") {
                            op = args.pop()
                        }
                        var onePage = args.length === 1
                                || (args.length === 2 && (args[1] === undefined || _isPropertyMap(args[1])))
                        if (!_isPage(target) || !onePage) {
                            return stackView.pushItems(Array.isArray(target) ? target : args, op)
                        }
                        var item = null
                        var loaded = applicationWindow._createPage(target, args[1], function(page) {
                            item = stackView.pushItem(page, {}, op)
                        })
                        return loaded ? item : null
                    }

                    // StackView.replace() of a url or a Component that fails to load only logs a warning; the user is
                    // not told. Load the page here: a page that loads replaces the current page, a broken page shows
                    // ErrorStackPage on top of it, so that back returns to the current page.
                    // Other arguments (items, several pages) go to StackView as they are. As in StackView, a target
                    // item in the stack before the page is replaced together with the pages above it; null is the
                    // first page.
                    function replace(page, properties, operation) {
                        var args = applicationWindow._resolveForCaller(Array.prototype.slice.call(arguments))
                        _dropImmediate("replace", args)
                        var op = stackView.depth === 0 ? StackView.Immediate : StackView.ReplaceTransition
                        if (args.length > 1 && typeof args[args.length - 1] === "number") {
                            op = args.pop()
                        }
                        var index = stackView.depth - 1
                        if (args.length > 1 && args[0] === null) {
                            index = 0
                            args.shift()
                        } else if (args.length > 1) {
                            for (let i = 0; i < stackView.depth; i++) {
                                if (args[0] === stackView.get(i, StackView.DontLoad)) {
                                    index = i
                                    args.shift()
                                    break
                                }
                            }
                        }
                        function replaceFromIndex(pages, pageProperties) {
                            if (index < stackView.depth - 1) {
                                stackView.popToIndex(index, StackView.Immediate)
                            }
                            if (Array.isArray(pages)) {
                                return stackView.replaceCurrentItem(pages, op)
                            }
                            return stackView.replaceCurrentItem(pages, pageProperties, op)
                        }
                        var source = args[0]
                        var onePage = args.length === 1
                                || (args.length === 2 && (args[1] === undefined || _isPropertyMap(args[1])))
                        if (!_isPage(source) || !onePage) {
                            return replaceFromIndex(Array.isArray(source) ? source : args)
                        }
                        var result = null
                        var loaded = applicationWindow._createPage(source, args[1], function(newPage, failed) {
                            if (failed) {
                                result = stackView.pushItem(newPage, {}, op === StackView.Immediate
                                                            ? StackView.Immediate : StackView.PushTransition)
                            } else {
                                result = replaceFromIndex(newPage, {})
                            }
                        })
                        return loaded ? result : null
                    }

                    anchors.top: applicationWindow.isUiPortrait && toolBar.visible ? toolBar.bottom : parent.top
                    anchors.right: parent.right
                    anchors.left: applicationWindow.isUiPortrait || !toolBar.visible ? parent.left : toolBar.right
                    anchors.leftMargin: mainMenuPanel.visible && mainMenuPanel.besideStack ? applicationWindow.mainMenuWidth : 0
                    anchors.bottom: parent.bottom

                    property real panelSize: 0
                    property real previousImSize: 0
                    property real imSize: {
                        if (!Qt.application.active) {
                            return 0
                        }
                        return applicationWindow._keyboardSizeAtContentBottom(Qt.inputMethod.keyboardRectangle,
                                                                              contentArea.rotation,
                                                                              backgroundItem.width,
                                                                              backgroundItem.height)
                    }

                    onImSizeChanged: {
                        if (imSize <= 0 && previousImSize > 0) {
                            imShowAnimation.stop()
                            imHideAnimation.start()
                        } else if (imSize > 0 && previousImSize <= 0) {
                            imHideAnimation.stop()
                            imShowAnimation.to = imSize
                            imShowAnimation.start()
                        } else {
                            imShowAnimation.stop()
                            panelSize = imSize
                        }

                        previousImSize = imSize
                    }
                    // The page has its final size when the space for the keyboard is complete
                    onPanelSizeChanged: {
                        if (panelSize > 0 && panelSize === imSize) {
                            Qt.callLater(applicationWindow._showActiveFocusItem)
                        }
                    }
                    Window.onActiveFocusItemChanged: Qt.callLater(applicationWindow._showActiveFocusItem)
                    clip: true
                    Component.onCompleted: {
                        stackInitialized = true
                    }
                    //IMPORTANT: this property makes it so that at app startup we wait for the initial page to be pushed
                    //before determining the initial ui orientation (see the states logic below)
                    //If we don't use this, the orientation will change first time based on NemoWindow's allowedOrientation,
                    //and the second time based on the allowedOrientations of the initialItem of the stack.
                    //Using this property avoids that, and make the UI directly start in the correct orientation
                    //TODO: find a cleaner way to do it (if there's any)
                    property bool stackInitialized: false
                    onStackInitializedChanged: if (stackInitialized) {
                                                   if (!applicationWindow._rootItem) {
                                                       applicationWindow._rootItem = stackView.currentItem
                                                   }
                                                   applicationWindow.updateOrientation()
                                               }

                    //this has to be a function, property won't work inside onCurrentItemChanged, as the property binding hasn't been updated yet there
                    //(hence we'd be using the old currentItem)
                    function _isCurrentItemNemoPage()
                    {
                        return currentItem && currentItem.hasOwnProperty("__isNemoPage")
                    }

                    //update orientation constraints when a Page is pushed/popped
                    onCurrentItemChanged: {
                        applicationWindow.updateOrientation()
                    }
                    onBusyChanged: {
                        applicationWindow.updateOrientation()
                    }

                    //This properties are accessible for free by the Page via Stack.view.<property>
                    readonly property int orientation: contentArea.uiOrientation
                    property alias orientationTransitionRunning: contentArea.orientationTransitionRunning

                    Connections {
                        id: pageConn
                        target: stackView._isCurrentItemNemoPage() ? stackView.currentItem : null
                        function onAllowedOrientationsChanged() { applicationWindow.updateOrientation() }
                    }

                    SequentialAnimation {
                        id: imHideAnimation
                        PauseAnimation {
                            duration:  200
                        }
                        NumberAnimation {
                            target: stackView
                            property: 'panelSize'
                            to: 0
                            duration:200
                            easing.type: Easing.InOutQuad
                        }
                    }

                    NumberAnimation {
                        id: imShowAnimation
                        target: stackView
                        property: 'panelSize'
                        duration:  200
                        easing.type: Easing.InOutQuad
                    }

                }

                // While the header drawer is open the page takes no input: a tap on it closes the drawer, a swipe up
                // (portrait) or left (landscape) pushes the drawer closed with the finger
                MouseArea {
                    id: drawerScrim
                    property real startMouseCoord: 0
                    property bool swiped: false

                    anchors.fill: parent
                    // Stays enabled until the release when the drag closes the drawer
                    enabled: toolBar.visible && (toolBar.drawerOpen || pressed)
                    // The back gesture and the page must not take the drag
                    preventStealing: true

                    function mouseCoord(mouse) {
                        return applicationWindow.isUiPortrait ? mouse.y : mouse.x
                    }

                    onPressed: function(mouse) {
                        swiped = false
                        startMouseCoord = mouseCoord(mouse)
                        toolBar.startPageDrag()
                    }
                    onPositionChanged: function(mouse) {
                        const delta = mouseCoord(mouse) - startMouseCoord
                        if (Math.abs(delta) > Qt.styleHints.startDragDistance) {
                            swiped = true
                        }
                        if (swiped) {
                            toolBar.movePageDrag(delta)
                        }
                    }
                    onReleased: function(mouse) {
                        toolBar.endPageDrag(mouseCoord(mouse) - startMouseCoord, swiped)
                    }
                    onCanceled: toolBar.endPageDrag(0, true)

                    Rectangle {
                        anchors.fill: parent
                        color: "black"
                        opacity: 0.3 * toolBar.drawerOpenFraction
                    }
                }

                Header {
                    id: toolBar
                    visible: applicationWindow._headerShown
                    stackView: applicationWindow.pageStack
                    appWindow: applicationWindow
                }
            }
        }
    }
}
