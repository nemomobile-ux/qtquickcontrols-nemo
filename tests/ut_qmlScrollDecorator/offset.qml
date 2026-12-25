// SPDX-License-Identifier: LGPL-2.1-or-later
import QtQuick
import Nemo.Controls

Item {
    width: 360
    height: 720

    Flickable {
        id: flickable
        objectName: "flickable"
        y: 100
        width: parent.width
        height: 400
        contentHeight: 1600
    }

    ScrollDecorator {
        objectName: "decorator"
        flickable: flickable
    }
}
