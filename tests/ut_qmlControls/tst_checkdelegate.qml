// SPDX-License-Identifier: LGPL-2.1-or-later
import QtQuick
import QtTest

import Nemo
import Nemo.Controls

Item {
    id: root

    width: 480
    height: 720

    Component {
        id: delegateComponent
        CheckDelegate {
            width: root.width
            text: "Row of digits"
        }
    }

    Component {
        id: spyComponent
        SignalSpy {
            signalName: "clicked"
        }
    }

    TestCase {
        name: "CheckDelegate"
        when: windowShown

        function createDelegate(properties) {
            const control = createTemporaryObject(delegateComponent, root, properties)
            const spy = createTemporaryObject(spyComponent, root, {target: control})
            return [control, spy]
        }

        function test_tapText() {
            const [control, spy] = createDelegate({})
            mouseClick(control.contentItem, 10, control.contentItem.height / 2)
            verify(control.checked)
            compare(spy.count, 1)
            mouseClick(control.contentItem, 10, control.contentItem.height / 2)
            verify(!control.checked)
            compare(spy.count, 2)
        }

        function test_tapIndicator() {
            const [control, spy] = createDelegate({checked: true})
            mouseClick(control.indicator)
            verify(!control.checked)
            compare(spy.count, 1)
        }

        function test_tristate() {
            const [control, spy] = createDelegate({tristate: true})
            mouseClick(control)
            compare(control.checkState, Qt.PartiallyChecked)
            verify(control.indicator.indeterminate)
            mouseClick(control)
            compare(control.checkState, Qt.Checked)
            verify(!control.indicator.indeterminate)
            compare(spy.count, 2)
        }

        function test_indeterminate() {
            const [control, spy] = createDelegate({checked: true, indeterminate: true})
            verify(control.indicator.indeterminate)
            verify(control.indicator.checked)
            control.indeterminate = false
            verify(!control.indicator.indeterminate)
        }

        function test_layout() {
            const [control, spy] = createDelegate({})
            compare(control.height, Theme.itemHeightLarge)
            compare(control.indicator.x + control.indicator.width, control.width - control.rightPadding)
            verify(control.contentItem.x + control.contentItem.width <= control.indicator.x + control.indicator.width)
            verify(control.contentItem.x + control.contentItem.width - control.contentItem.rightPadding <= control.indicator.x)
        }

        // The Nemo Label, not the one of the Qt Quick Controls style
        function test_labelStyle() {
            const [control, spy] = createDelegate({})
            verify(Qt.colorEqual(control.contentItem.color, Theme.textColor))
            compare(control.contentItem.font.pixelSize, Theme.fontSizeMedium)
        }

        function test_longTextWraps() {
            const [control, spy] = createDelegate({width: 200,
                text: "Use satellite location in flight mode and when roaming abroad"})
            verify(control.contentItem.lineCount > 1)
            verify(control.height >= control.contentItem.implicitHeight)
            compare(control.indicator.x + control.indicator.width, control.width - control.rightPadding)
        }
    }
}
