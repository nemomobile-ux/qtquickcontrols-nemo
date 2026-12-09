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

#include "ut_qmllistviewitemwithactions.h"
#include <QQuickItem>
#include <QtTest/QtTest>
#include <qmltest.h>

void Ut_QmlListViewItemWithActions::checkWarning()
{
    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlListViewItemWithActions/test.qml");
    QEXPECT_FAIL("", "Default icon images/listview-icon-template-s.svg is in qrc:/images/images/", Continue);
    QCOMPARE(test->warnings(), 0);
}

void Ut_QmlListViewItemWithActions::hiddenActionsTakeNoClicks()
{
    QmlTest* test = new QmlTest(QString(SOURCE_DIR) + "/tests/ut_qmlListViewItemWithActions/actions.qml");
    QVERIFY(QTest::qWaitForWindowExposed(test));
    QObject* root = test->rootObject();

    // The hidden action lies left of the item, at x 100-200 of the window.
    QTest::mouseClick(test, Qt::LeftButton, Qt::NoModifier, QPoint(150, 50));
    QCOMPARE(root->property("actionClicks").toInt(), 0);

    // Press and hold shows the actions inside the item; the action is then at x 200-300.
    QTest::mousePress(test, Qt::LeftButton, Qt::NoModifier, QPoint(400, 50));
    QTest::qWait(1200);
    QTest::mouseRelease(test, Qt::LeftButton, Qt::NoModifier, QPoint(400, 50));
    QTest::qWait(400);
    QTest::mouseClick(test, Qt::LeftButton, Qt::NoModifier, QPoint(250, 50));
    QCOMPARE(root->property("actionClicks").toInt(), 1);
    delete test;
}

QTEST_MAIN(Ut_QmlListViewItemWithActions)
