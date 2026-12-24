// SPDX-License-Identifier: LGPL-2.1-or-later
import QtQuick
import Nemo
import Nemo.Controls

Rectangle {
    width: 400
    height: 100
    color: Theme.backgroundColor

    ListViewItemWithActions {
        width: 400
        height: 100
        label: "Press"
        iconVisible: false
        showNext: false
    }
}
