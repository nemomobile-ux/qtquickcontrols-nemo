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

#include "ut_imageprovider.h"
#include <MDConfItem>
#include <QtTest/QtTest>
#include <nemoimageprovider.h>

// dconf of the machine that runs the test doesn't matter: the theme is always glacier
QVariant MDConfItem::value(const QVariant& def) const
{
    return def;
}

// The provider reads the theme from M_THEME_DIR: a glacier theme with one icon, "file"
void Ut_ImageProvider::initTestCase()
{
    QVERIFY(m_themeDir.isValid());
    const QString themePath = m_themeDir.path() + "/glacier";
    const QString iconsPath = themePath + "/meegotouch/icons";
    QVERIFY(QDir().mkpath(iconsPath));
    QFile index(themePath + "/index.theme");
    QVERIFY(index.open(QIODevice::WriteOnly));
    index.write("[X-MeeGoTouch-Metatheme]\nName=glacier\n");
    index.close();
    QImage icon(64, 64, QImage::Format_ARGB32);
    icon.fill(Qt::white);
    QVERIFY(icon.save(iconsPath + "/file.png"));
    qputenv("M_THEME_DIR", m_themeDir.path().toUtf8());
}

void Ut_ImageProvider::getImage()
{
    NemoImageProvider* imageProvider = new NemoImageProvider();
    QImage providerImage = imageProvider->requestImage(QString("file"), nullptr, QSize(100, 100));

    QCOMPARE(providerImage.isNull(), false);
}

void Ut_ImageProvider::getWrongImage()
{
    NemoImageProvider* imageProvider = new NemoImageProvider();
    QImage providerImage = imageProvider->requestImage(QString("wrong"), nullptr, QSize(100, 100));

    QCOMPARE(providerImage.isNull(), true);
}

void Ut_ImageProvider::getImageBySize()
{
    NemoImageProvider* imageProvider = new NemoImageProvider();
    QImage providerImage = imageProvider->requestImage(QString("file"), nullptr, QSize(100, 150));

    QCOMPARE(providerImage.width(), 100);
    QCOMPARE(providerImage.height(), 150);
}

void Ut_ImageProvider::getPximap()
{
    NemoImageProvider* imageProvider = new NemoImageProvider();
    QPixmap providerPixmap = imageProvider->requestPixmap(QString("file"), nullptr, QSize(100, 100));

    QCOMPARE(providerPixmap.isNull(), false);
}

void Ut_ImageProvider::getWrongPximap()
{
    NemoImageProvider* imageProvider = new NemoImageProvider();
    QPixmap providerPixmap = imageProvider->requestPixmap(QString("wrong"), nullptr, QSize(100, 100));

    QCOMPARE(providerPixmap.isNull(), true);
}

void Ut_ImageProvider::getPximapBySize()
{
    NemoImageProvider* imageProvider = new NemoImageProvider();
    QPixmap providerPixmap = imageProvider->requestPixmap(QString("file"), nullptr, QSize(95, 105));

    QCOMPARE(providerPixmap.width(), 95);
    QCOMPARE(providerPixmap.height(), 105);
}

void Ut_ImageProvider::getHicolorPngIcon()
{
    // Flatpak apps export PNG icons in sized hicolor directories of an XDG data directory
    QTemporaryDir dataDir;
    QStringList sizes = QStringList() << "64" << "128";
    for (const QString& size : sizes) {
        QString appsDir = dataDir.path() + "/icons/hicolor/" + size + "x" + size + "/apps";
        QVERIFY(QDir().mkpath(appsDir));
        QImage icon(size.toInt(), size.toInt(), QImage::Format_ARGB32);
        icon.fill(Qt::red);
        QVERIFY(icon.save(appsDir + "/io.example.FlatpakApp.png"));
    }
    qputenv("XDG_DATA_HOME", dataDir.path().toUtf8() + "/home");
    qputenv("XDG_DATA_DIRS", dataDir.path().toUtf8());

    NemoImageProvider* imageProvider = new NemoImageProvider();
    QImage providerImage = imageProvider->requestImage(QString("io.example.FlatpakApp"), nullptr, QSize());

    QCOMPARE(providerImage.width(), 128);
}

// The cache must not return an icon in the color of an earlier request
void Ut_ImageProvider::getImageInTwoColors()
{
    QTemporaryDir dataDir;
    const QString appsDir = dataDir.path() + "/icons/hicolor/64x64/apps";
    QVERIFY(QDir().mkpath(appsDir));
    QImage icon(64, 64, QImage::Format_ARGB32);
    icon.fill(Qt::white);
    QVERIFY(icon.save(appsDir + "/io.example.ColorApp.png"));
    qputenv("XDG_DATA_HOME", dataDir.path().toUtf8() + "/home");
    qputenv("XDG_DATA_DIRS", dataDir.path().toUtf8());

    NemoImageProvider imageProvider;
    const QSize size(64, 64);
    QCOMPARE(imageProvider.requestImage("io.example.ColorApp?red", nullptr, size).pixelColor(32, 32), QColor(Qt::red));
    QCOMPARE(imageProvider.requestImage("io.example.ColorApp?blue", nullptr, size).pixelColor(32, 32), QColor(Qt::blue));
    QCOMPARE(imageProvider.requestImage("io.example.ColorApp", nullptr, size).pixelColor(32, 32), QColor(Qt::white));
}

QTEST_MAIN(Ut_ImageProvider)
