/****************************************************************************************
**
** Copyright (C) 2019-2026 Chupligin Sergey <neochapay@gmail.com>
** All rights reserved.
**
** You may use this file under the terms of BSD license as follows:
**
** Redistribution and use in source and binary forms, with or without
** modification, are permitted provided that the following conditions are met:
**     * Redistributions of source code must retain the above copyright
**       notice, this list of conditions and the following disclaimer.
**     * Redistributions in binary form must reproduce the above copyright
**       notice, this list of conditions and the following disclaimer in the
**       documentation and/or other materials provided with the distribution.
**     * Neither the name of the author nor the
**       names of its contributors may be used to endorse or promote products
**       derived from this software without specific prior written permission.
**
** THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
** ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
** WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
** DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDERS OR CONTRIBUTORS BE LIABLE FOR
** ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
** (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
** LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
** ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
** (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
** SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
**
****************************************************************************************/

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects

import Nemo

Image {
    id: nemoIcon
    property bool colorized: true
    property color color: Theme.textColor

    layer.enabled: colorized
    // The software renderer (offscreen tests) has no shaders and draws a MultiEffect as nothing
    layer.effect: GraphicsInfo.api === GraphicsInfo.Software ? canvasEffect : shaderEffect

    Component {
        id: shaderEffect
        MultiEffect {
            // Colorization keeps the luminance, and a black icon would stay black: make all pixels white first
            contrast: -1
            brightness: 0.5
            colorization: 1
            colorizationColor: nemoIcon.color
        }
    }

    Component {
        id: canvasEffect
        Canvas {
            // The same result as the MultiEffect: the color with the alpha of the picture.
            // A relative source is relative to the file that uses the icon, as in Image.
            readonly property url picture: Qt.resolvedUrl(nemoIcon.source, nemoIcon)
            readonly property color color: nemoIcon.color
            readonly property int status: nemoIcon.status
            Component.onCompleted: {
                if (picture.toString() !== "") {
                    loadImage(picture)
                }
            }
            onPictureChanged: {
                if (picture.toString() !== "") {
                    loadImage(picture)
                }
            }
            onImageLoaded: requestPaint()
            onColorChanged: requestPaint()
            onStatusChanged: requestPaint()
            onPaint: {
                const context = getContext("2d")
                context.clearRect(0, 0, width, height)
                if (!isImageLoaded(picture)) {
                    return
                }
                context.globalCompositeOperation = "source-over"
                context.drawImage(picture, (width - nemoIcon.paintedWidth) / 2, (height - nemoIcon.paintedHeight) / 2,
                                  nemoIcon.paintedWidth, nemoIcon.paintedHeight)
                context.globalCompositeOperation = "source-in"
                context.fillStyle = color
                context.fillRect(0, 0, width, height)
            }
        }
    }
}
