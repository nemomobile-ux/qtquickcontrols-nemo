// SPDX-License-Identifier: LGPL-2.1-or-later
import QtQuick
import QtTest

import Nemo
import "../../src/dialogs/qml"

// With the window animation off in the Desktop settings, dialogs open and close at once.
// Not a tst_ file: ctest runs it alone, with NEMO_TEST_WINDOW_ANIMATION=0
Item {
    id: root

    width: 360
    height: 720

    Component {
        id: simpleComponent
        Dialog { acceptText: "OK" }
    }

    Component {
        id: queryComponent
        QueryDialog { acceptText: "OK"; cancelText: "Cancel" }
    }

    Component {
        id: customComponent
        CustomDialog { acceptText: "OK"; cancelText: "Cancel" }
    }

    Component {
        id: selectionComponent
        SelectionDialog {
            acceptText: "OK"
            cancelText: "Cancel"
            model: ListModel {
                ListElement { name: "one" }
            }
        }
    }

    TestCase {
        name: "DialogsNoAnimation"
        when: windowShown

        function init() {
            failOnWarning(/Binding loop/)
        }

        function test_noSlide_data() {
            return [
                {tag: "Dialog", component: simpleComponent},
                {tag: "QueryDialog", component: queryComponent},
                {tag: "CustomDialog", component: customComponent},
                {tag: "SelectionDialog", component: selectionComponent}
            ]
        }

        function test_noSlide(data) {
            compare(Theme.windowAnimation, false)
            const dialog = createTemporaryObject(data.component, root)
            dialog.open()
            compare(dialog.y, 0)
            verify(dialog.visible)
            dialog.close()
            compare(dialog.y, root.height)
            verify(!dialog.visible)
        }
    }
}
