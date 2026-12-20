import QtQuick
import QtTest

import Nemo.Controls

// glacier-settings sets the index of a closed roller while its items are created (Display > Theme)
TestCase {
    id: testCase
    name: "GlacierRoller"
    when: windowShown
    width: 400
    height: 400

    ListModel {
        id: themes
        ListElement { name: "nemo" }
        ListElement { name: "orange" }
        ListElement { name: "purple" }
    }

    Component {
        id: rollerComponent
        GlacierRoller {
            id: roller
            width: 400
            model: themes
            delegate: GlacierRollerItem {
                property string name: model.name
                Text {
                    height: roller.itemHeight
                    text: name
                }
                Component.onCompleted: {
                    if (name === "purple") {
                        roller.currentIndex = index
                    }
                }
            }
        }
    }

    function findView(item) {
        for (var i = 0; i < item.children.length; i++) {
            if (item.children[i].pathItemCount !== undefined) {
                return item.children[i]
            }
        }
        return null
    }

    // The delegate whose middle is inside the closed roller: the one the user sees
    function shownName(view) {
        for (var i = 0; i < view.children.length; i++) {
            var item = view.children[i]
            if (item.name === undefined) {
                continue
            }
            var middle = item.mapToItem(view, 0, item.height / 2).y
            if (middle > 0 && middle < view.height) {
                return item.name
            }
        }
        return ""
    }

    function test_closedRollerShowsCurrentItem() {
        var roller = createTemporaryObject(rollerComponent, testCase)
        var view = findView(roller)
        verify(view !== null)
        compare(roller.currentIndex, 2)
        tryVerify(function() { return shownName(view) === "purple" }, 2000,
                  "The closed roller shows " + shownName(view) + ", not the current item")
    }
}
