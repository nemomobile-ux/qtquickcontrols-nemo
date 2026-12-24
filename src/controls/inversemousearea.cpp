/*
 * Copyright (C) 2023 Chupligin Sergey <neochapay@gmail.com>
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

#include "inversemousearea.h"

#include <QMouseEvent>
#include <QQuickWindow>

InverseMouseArea::InverseMouseArea(QQuickItem* parent)
    : QQuickItem(parent)
    , m_active(true)
{
    connect(this, &QQuickItem::windowChanged, this, &InverseMouseArea::resetFilterOnWindowUpdate);

    connect(this, &QQuickItem::enabledChanged, this, &QQuickItem::update);
    connect(this, &QQuickItem::visibleChanged, this, &QQuickItem::update);
}

InverseMouseArea::~InverseMouseArea()
{
    if (m_filteredWindow) {
        m_filteredWindow->removeEventFilter(this);
    }
}

bool InverseMouseArea::active() const
{
    return m_active;
}

void InverseMouseArea::setActive(bool newActive)
{
    if (m_active == newActive) {
        return;
    }

    m_active = newActive;

    if (m_filteredWindow) {
        if (m_active) {
            m_filteredWindow->installEventFilter(this);
        } else {
            m_filteredWindow->removeEventFilter(this);
        }
    }

    emit activeChanged();
}

bool InverseMouseArea::modal() const
{
    return m_modal;
}

void InverseMouseArea::setModal(bool newModal)
{
    if (m_modal == newModal) {
        return;
    }
    m_modal = newModal;
    emit modalChanged();
}

bool InverseMouseArea::eventFilter(QObject* object, QEvent* event)
{
    Q_UNUSED(object);
    if (!m_active) {
        return false;
    }

    switch (event->type()) {
    case QEvent::MouseButtonPress:
    case QEvent::TouchBegin: {
        QPointerEvent* pointerEvent = static_cast<QPointerEvent*>(event);
        if (!contains(pointerEvent->point(0).scenePosition())) {
            // The rest of the press goes nowhere either, even when the slot makes this area non-modal
            m_blockingPress = m_modal;
            emit pressed();
        }
        return m_blockingPress;
    }
    case QEvent::MouseMove:
    case QEvent::TouchUpdate:
        return m_blockingPress;
    case QEvent::MouseButtonRelease:
    case QEvent::TouchEnd:
    case QEvent::TouchCancel: {
        const bool blocked = m_blockingPress;
        m_blockingPress = false;
        return blocked;
    }
    default:
        return false;
    }
}

void InverseMouseArea::itemChange(ItemChange change, const ItemChangeData& value)
{
    QQuickItem::itemChange(change, value);
    if (change == ItemSceneChange) {
        resetFilterOnWindowUpdate(value.window);
    }
}

void InverseMouseArea::resetFilterOnWindowUpdate(QQuickWindow* win)
{
    if (m_filteredWindow == win) {
        return;
    }

    if (m_filteredWindow) {
        m_filteredWindow->removeEventFilter(this);
    }

    m_filteredWindow = win;

    if (m_filteredWindow && m_active) {
        m_filteredWindow->installEventFilter(this);
    }
}

bool InverseMouseArea::contains(const QPointF& point) const
{
    if (!m_active || !parentItem()) {
        return false;
    }

    const QPointF parentTopLeft = parentItem()->mapToScene(QPointF(0, 0));

    return QRectF(parentTopLeft, QSizeF(parentItem()->width(), parentItem()->height())).contains(point);
}
