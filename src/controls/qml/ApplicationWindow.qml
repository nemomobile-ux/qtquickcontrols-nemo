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
    contentOrientation: contentArea.rotation === 90 ? Qt.LandscapeOrientation
                                                    : contentArea.rotation === 270 ? Qt.InvertedLandscapeOrientation
                                                                                   : contentArea.uiOrientation

    property Item _rootItem: null
    property alias mainMenu: mainMenuArea.sourceComponent
    // At a large scale the menu leaves more than half of the window to the page
    property int mainMenuWidth: Math.min(Theme.itemWidthExtraLarge, Math.max(width, height) * 0.4)

    color: Theme.backgroundColor

    onGoBack: {
        pageStack.pop()
    }

    function _isSideBySideMainMenuVisible() {
        // When the main menu is shown as a persistent side panel (visible but not full-screen),
        // navigation switches the content page while keeping the side menu visible.
        return mainMenuArea.width > 0 && mainMenuArea.width < contentArea.width
    }

    // StackView destroys only the pages that it creates itself.
    function _destroyWhenRemoved(page) {
        page.StackView.removed.connect(function() { page.destroy() })
    }

    // Safe wrappers for StackView navigation:
    // - load/create failures show ErrorStackPage instead of passing an invalid item to the stack
    // - while a side-by-side main menu is visible, push() switches content (push from root, replace thereafter) so the root item remains available for back/up navigation in portrait
    function push(url, params) {
        if (!params) {
            params = {}
        }
        var component = Qt.createComponent(url)

        function finishPush() {
            if (component.status === Component.Ready) {
                var page = component.createObject(pageStack, params)
                if (!page) {
                    console.warn("Error creating object from component", url, component.errorString())
                    pageStack.push(Qt.resolvedUrl("ErrorStackPage.qml"), {error: component.errorString()})
                } else if (_isSideBySideMainMenuVisible()) {
                    _destroyWhenRemoved(page)
                    // In side-by-side mode the menu stays visible as a panel, so navigation
                    // switches the content view. Keep the root item below the selected content
                    // (push from depth 1, replace thereafter) to preserve back/up navigation
                    // when switching to portrait.
                    if (pageStack.depth <= 1) {
                        pageStack.push(page)
                    } else {
                        pageStack.replace(page)
                    }
                } else {
                    _destroyWhenRemoved(page)
                    pageStack.push(page)
                }
            } else if (component.status === Component.Error) {
                console.warn("Error loading component", url, component.errorString())
                pageStack.push(Qt.resolvedUrl("ErrorStackPage.qml"), {error: component.errorString()})
            }

            if (component.status !== Component.Loading) {
                component.destroy()
            }
        }

        if (component.status === Component.Loading) {
            component.statusChanged.connect(finishPush)
        } else {
            finishPush()
        }
    }

    function pop() {
        pageStack.pop()
    }

    // Replaces the current stack item with a newly created page (or shows ErrorStackPage on failure).
    function replace(url, params) {
        if (!params) {
            params = {}
        }
        var component = Qt.createComponent(url)

        function finishReplace() {
            if (component.status === Component.Ready) {
                var page = component.createObject(pageStack, params)
                if (!page) {
                    console.warn("Error creating object from component", url, component.errorString())
                    pageStack.push(Qt.resolvedUrl("ErrorStackPage.qml"), {error: component.errorString()})
                } else {
                    _destroyWhenRemoved(page)
                    pageStack.replace(page)
                }
            } else if (component.status === Component.Error) {
                console.warn("Error loading component", url, component.errorString())
                pageStack.push(Qt.resolvedUrl("ErrorStackPage.qml"), {error: component.errorString()})
            }

            if (component.status !== Component.Loading) {
                component.destroy()
            }
        }

        if (component.status === Component.Loading) {
            component.statusChanged.connect(finishReplace)
        } else {
            finishReplace()
        }
    }

    Timer {
        id: _errorTimer
        property string errorString
        interval: 50
        repeat: false
        onTriggered: {
            pageStack.replace(Qt.resolvedUrl("ErrorStackPage.qml"), {error: errorString})
            errorString = ""
        }
    }

    Connections {
        target: pageStack
        function onBusyChanged(busy) {
            if (_errorTimer.errorString && !pageStack.busy) {
                _errorTimer.start()
            }
        }

        function onCurrentItemChanged(currentItem) {
            if (!pageStack.currentItem) {
                return
            }
            var qmltype = pageStack.currentItem.toString()
            if (qmltype.slice(0, 10) === "QQuickText") {
                _errorTimer.errorString = pageStack.currentItem.text
            }
        }
    }

    function updateOrientation()
    {
        if (!stackView.stackInitialized) {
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

                property alias defaultOrientationTransition: orientationState.defaultTransition

                // This is used for states switching
                property int filteredOrientation

                //this is the reliable value which changes during the orientation transition
                property int uiOrientation

                property bool orientationTransitionRunning: false

                Loader{
                    id: mainMenuArea
                    clip: true
                    visible: width != 0
                    width: if(sourceComponent === null) {
                               return 0
                           } else if (applicationWindow.isUiPortrait) {
                               if (stackView.depth > 1) {
                                   return 0
                               }
                               if (applicationWindow._rootItem && stackView.currentItem && stackView.currentItem !== applicationWindow._rootItem) {
                                   return 0
                               }
                               return parent.width
                           } else {
                               return applicationWindow.mainMenuWidth
                           }

                    anchors{
                        top: applicationWindow.isUiPortrait ? toolBar.bottom : parent.top
                        bottom: parent.bottom
                        left: applicationWindow.isUiPortrait ? parent.left : toolBar.right
                    }

                    onLoaded: {
                        if (item && width > 0) {
                            item.forceActiveFocus()
                        }
                    }

                    onWidthChanged: {
                        if (item && width > 0 && stackView.depth <= 1) {
                            item.forceActiveFocus()
                        }
                    }

                    function recalcMainMenuWidth() {
                        if(sourceComponent === null) {
                            return 0
                        } else if (applicationWindow.isUiPortrait) {
                            if(stackView.depth <= 1) {
                                return parent.width
                            } else {
                                return 0
                            }
                        } else {
                            return Theme.itemWidthExtraLarge
                        }
                    }

                    Connections{
                        target: applicationWindow
                        function onIsUiPortraitChanged() {
                            mainMenuArea.recalcMainMenuWidth()
                        }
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
                    anchors.top: mainMenuArea.top
                    anchors.right: parent.right
                    anchors.left: mainMenuArea.right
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

                Header {
                    id: toolBar
                    stackView: applicationWindow.pageStack
                    appWindow: applicationWindow
                }

                Item {
                    id: orientationState

                    state: 'Unanimated'

                    states: [
                        State {
                            name: 'Unanimated'
                            when: !stackView || !stackView.stackInitialized
                        },
                        State {
                            name: 'Portrait'
                            when: contentArea.filteredOrientation === Qt.PortraitOrientation && stackView.stackInitialized
                            PropertyChanges {
                                target: contentArea
                                restoreEntryValues: false
                                width: _horizontalDimension
                                height: _verticalDimension
                                rotation: 0
                                uiOrientation: Qt.PortraitOrientation
                            }
                            AnchorChanges {
                                target: clipping
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: undefined
                                anchors.bottom: undefined
                            }
                        },
                        State {
                            name: 'Landscape'
                            when: contentArea.filteredOrientation === Qt.LandscapeOrientation && stackView.stackInitialized
                            PropertyChanges {
                                target: contentArea
                                restoreEntryValues: false
                                width: _verticalDimension
                                height: _horizontalDimension
                                rotation: 270
                                uiOrientation: Qt.LandscapeOrientation
                            }
                            AnchorChanges {
                                target: clipping
                                anchors.top: undefined
                                anchors.left: parent.left
                                anchors.right: undefined
                                anchors.bottom: parent.bottom
                            }
                        },
                        State {
                            name: 'PortraitInverted'
                            when: contentArea.filteredOrientation === Qt.InvertedPortraitOrientation && stackView.stackInitialized
                            PropertyChanges {
                                target: contentArea
                                restoreEntryValues: false
                                width: _horizontalDimension
                                height: _verticalDimension
                                rotation: 180
                                uiOrientation: Qt.InvertedPortraitOrientation
                            }
                            AnchorChanges {
                                target: clipping
                                anchors.top: undefined
                                anchors.left: undefined
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                            }
                        },
                        State {
                            name: 'LandscapeInverted'
                            when: contentArea.filteredOrientation === Qt.InvertedLandscapeOrientation && stackView.stackInitialized
                            PropertyChanges {
                                target: contentArea
                                restoreEntryValues: false
                                width: _verticalDimension
                                height: _horizontalDimension
                                rotation: 90
                                uiOrientation: Qt.InvertedLandscapeOrientation
                            }
                            AnchorChanges {
                                target: clipping
                                anchors.top: undefined
                                anchors.left: undefined
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                            }
                        }
                    ]

                    property Transition defaultTransition: Transition {
                        to: 'Portrait,Landscape,PortraitInverted,LandscapeInverted'
                        from: 'Portrait,Landscape,PortraitInverted,LandscapeInverted'
                        SequentialAnimation {
                            PropertyAction {
                                target: contentArea
                                property: 'orientationTransitionRunning'
                                value: true
                            }
                            NumberAnimation {
                                target: contentArea
                                property: 'opacity'
                                to: 0
                                duration: 150
                            }
                            PropertyAction {
                                target: contentArea
                                properties: 'width,height,rotation,uiOrientation'
                            }
                            AnchorAnimation {
                                duration: 0
                            }
                            NumberAnimation {
                                target: contentArea
                                property: 'opacity'
                                to: 1
                                duration: 150
                            }
                            PropertyAction {
                                target: contentArea
                                property: 'orientationTransitionRunning'
                                value: false
                            }
                        }
                    }

                    Component.onCompleted: {
                        if (transitions.length === 0) {
                            transitions = [ defaultTransition ]
                        }
                    }
                }
            }
        }
    }
}
