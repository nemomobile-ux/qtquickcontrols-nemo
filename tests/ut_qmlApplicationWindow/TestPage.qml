import QtQuick

import Nemo.Controls

Page {
    property var window: null

    Component.onDestruction: {
        if (window) {
            window.destroyedPages++
        }
    }
}
