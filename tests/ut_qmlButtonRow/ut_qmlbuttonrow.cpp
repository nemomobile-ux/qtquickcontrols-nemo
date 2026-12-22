/*
 * Copyright (C) 2025 Chupligin Sergey <neochapay@gmail.com>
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

#include "ut_qmlbuttonrow.h"
#include <QtTest/QtTest>
#include <QtQuick/QQuickItem>
#include <qmltest.h>

void Ut_QmlButtonRow::checkWarning()
{
    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlButtonRow/test.qml");
    QCOMPARE(test->warnings(), 0);
}

void Ut_QmlButtonRow::disabledParent()
{
    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlButtonRow/disabled.qml");
    QQuickItem* row = test->rootObject()->findChild<QQuickItem*>("row");
    QVERIFY(row);
    QCOMPARE(row->property("enabled").toBool(), false);
    QCOMPARE(row->opacity(), 0.5);
    delete test;
}

QTEST_MAIN(Ut_QmlButtonRow)
