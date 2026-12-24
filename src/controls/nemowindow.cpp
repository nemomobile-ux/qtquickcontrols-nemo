/*
 * Copyright (C) 2013 Andrea Bernabei <and.bernabei@gmail.com>
 * Copyright (C) 2021-2025 Chupligin Sergey <neochapay@gmail.com>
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

#include "nemowindow.h"
#include "nemofocussingleton.h"

#include <QGuiApplication>
#include <QInputMethod>
#include <QScreen>

#include <QtGlobal>

namespace {

qreal clampedGestureThreshold(qreal threshold)
{
    if (threshold <= 0.0) {
        return 0.25;
    }
    return qMin(threshold, 1.0);
}

bool isValidBackGestureEdge(Qt::Edge edge)
{
    return edge == Qt::LeftEdge || edge == Qt::RightEdge;
}

}

NemoWindow::NemoWindow(QWindow* parent)
    : QQuickWindow(parent)
    , m_filter(new EditFilter(this))
    , m_screen(nullptr)
    , m_allowExtendedEvents(!qEnvironmentVariableIsSet("NEMO_DISABLE_EXTENDED_EVENTS"))
    , m_backGestureThreshold(0.25)
    , m_backGestureEdge(Qt::LeftEdge)
{
    installEventFilter(m_filter);

    auto attachScreen = [this](QScreen* newScreen) {
        if (m_screen == newScreen) {
            return;
        }
        if (m_screen) {
            disconnect(m_screen, &QScreen::orientationChanged, this, &NemoWindow::orientationChanged);
        }
        m_screen = newScreen;
        if (m_screen) {
            connect(m_screen, &QScreen::orientationChanged, this, &NemoWindow::orientationChanged);
        }
    };

    attachScreen(screen());
    connect(this, &QWindow::screenChanged, this, attachScreen);
}

Qt::ScreenOrientation NemoWindow::primaryOrientation() const
{
    if (!m_screen) {
        return Qt::PrimaryOrientation;
    }
    return m_screen->primaryOrientation();
}

void NemoWindow::keyPressEvent(QKeyEvent* event)
{
    // The focused item gets the key first: a picture viewer may take Left for the previous picture. Only a key that
    // no item took goes back.
    event->ignore();
    QQuickWindow::keyPressEvent(event);
    if (event->isAccepted()) {
        return;
    }

    switch (event->key()) {
    case Qt::Key_Escape:
    case Qt::Key_Return:
    case Qt::Key_Backspace:
    case Qt::Key_Left:
        if (allowExtendedEvents()) {
            QObject* focusObject = QGuiApplication::focusObject();
            const bool textInputFocused = NemoFocusSingleton::instance()->edit() != nullptr
                || (focusObject
                    && (focusObject->inherits("QQuickTextInput")
                        || focusObject->inherits("QQuickTextEdit")))
                || (QGuiApplication::inputMethod()
                    && QGuiApplication::inputMethod()->queryFocusObject(Qt::ImEnabled, QVariant()).toBool());

            const bool isEditKey = event->key() == Qt::Key_Backspace
                || event->key() == Qt::Key_Return
                || event->key() == Qt::Key_Enter
                || event->key() == Qt::Key_Left;
            if (!(isEditKey && textInputFocused)) {
                event->accept();
                emit goBack();
            }
        }
        break;
    default:
        break;
    }
}

bool NemoWindow::allowExtendedEvents() const
{
    if (qEnvironmentVariableIsSet("NEMO_DISABLE_EXTENDED_EVENTS")) {
        return false;
    }
    return m_allowExtendedEvents;
}

void NemoWindow::setAllowExtendedEvents(bool newAllowExtendedEvents)
{
    if (qEnvironmentVariableIsSet("NEMO_DISABLE_EXTENDED_EVENTS") && newAllowExtendedEvents) {
        qWarning() << "Extended events disabled in env";
        return;
    }

    if (m_allowExtendedEvents == newAllowExtendedEvents) {
        return;
    }
    m_allowExtendedEvents = newAllowExtendedEvents;
    emit allowExtendedEventsChanged();
}

qreal NemoWindow::backGestureThreshold() const
{
    return m_backGestureThreshold;
}

void NemoWindow::setBackGestureThreshold(qreal threshold)
{
    const qreal normalized = clampedGestureThreshold(threshold);
    if (qFuzzyCompare(m_backGestureThreshold, normalized)) {
        return;
    }
    m_backGestureThreshold = normalized;
    emit backGestureThresholdChanged();
}

Qt::Edge NemoWindow::backGestureEdge() const
{
    return m_backGestureEdge;
}

void NemoWindow::setBackGestureEdge(Qt::Edge edge)
{
    if (!isValidBackGestureEdge(edge)) {
        qWarning() << "Unsupported back gesture edge, falling back to Qt::LeftEdge";
        edge = Qt::LeftEdge;
    }

    if (m_backGestureEdge == edge) {
        return;
    }

    m_backGestureEdge = edge;
    emit backGestureEdgeChanged();
}
