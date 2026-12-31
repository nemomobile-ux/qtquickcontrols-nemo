// SPDX-FileCopyrightText: 2026 Nemo Mobile contributors
// SPDX-License-Identifier: LGPL-2.1-or-later

import QtQuick
import QtTest

import Nemo.Controls

// A tap on the middle of the slider handle keeps the value: the handle is drawn where the Slider expects it
TestCase {
    id: testCase
    name: "SliderTap"
    when: windowShown
    visible: true
    width: 400
    height: 200

    Component {
        id: sliderComponent
        Slider {
            width: 300
            from: 0
            to: 100
            stepSize: 1
        }
    }

    function test_tapHandle_data() {
        return [
            { tag: "from", value: 0 },
            { tag: "middle", value: 50 },
            { tag: "to", value: 100 }
        ]
    }

    function test_tapHandle(data) {
        const slider = createTemporaryObject(sliderComponent, testCase, { value: data.value })
        waitForRendering(slider)
        mouseClick(slider.handle, slider.handle.width / 2, slider.handle.height / 2)
        compare(slider.value, data.value, "the value moved")
    }
}
