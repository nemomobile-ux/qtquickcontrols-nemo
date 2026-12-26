/*
 * Copyright (C) 2017 Eetu Kahelin
 * Copyright (C) 2023-2025 Chupligin Sergey <neochapay@gmail.com>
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

#include "editfilter.h"
#include "nemofocussingleton.h"
#include <QGuiApplication>
#include <QInputMethod>
#include <QKeyEvent>
#include <QPointer>
#include <QPointerEvent>
#include <QQuickItem>
#include <QStyleHints>
#include <QVariant>

EditFilter::EditFilter(QObject* parent)
    : QObject(parent)
{
}

bool EditFilter::eventFilter(QObject* obj, QEvent* event)
{
    if (event->type() == QEvent::MouseButtonPress || event->type() == QEvent::TouchBegin) {
        m_pressPosition = static_cast<QPointerEvent*>(event)->points().first().position();
    }

    if (event->type() == QEvent::MouseButtonRelease || event->type() == QEvent::TouchEnd) {
        QPointerEvent* pointerEvent = static_cast<QPointerEvent*>(event);
        const QEventPoint& point = pointerEvent->points().first();
        const QPointF position = point.position();
        const qreal distance = (position - m_pressPosition).manhattanLength();
        // A button with focusPolicy Qt.NoFocus does not take the focus, so it keeps the keyboard open too
        QQuickItem* grabber = qobject_cast<QQuickItem*>(pointerEvent->exclusiveGrabber(point));
        const bool noFocusButton
            = grabber && grabber->inherits("QQuickAbstractButton") && grabber->focusPolicy() == Qt::NoFocus;
        if (distance < QGuiApplication::styleHints()->startDragDistance() && !noFocusButton) {
            releaseFocusAfterTap(position);
        }
    }
    return QObject::eventFilter(obj, event);
}

// A tap outside the focused text field closes the keyboard. Scrolling and taps into a text field keep it open.
void EditFilter::releaseFocusAfterTap(const QPointF& position)
{
    QPointer<QQuickItem> edit = qobject_cast<QQuickItem*>(NemoFocusSingleton::instance()->edit());
    if (!edit || edit->contains(edit->mapFromScene(position))) {
        return;
    }

    // Queued: the tapped item gets the event first, so another text field can take the focus without closing the keyboard
    QMetaObject::invokeMethod(
        this, [edit]() {
            if (edit && NemoFocusSingleton::instance()->edit() == edit) {
                edit->setFocus(false);
            }
        },
        Qt::QueuedConnection);
}
