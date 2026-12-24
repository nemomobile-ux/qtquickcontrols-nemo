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

#include "ut_coretheme.h"
#include <QtTest/QtTest>
#include <theme.h>

#include <MDConfItem>
#include <QGuiApplication>
#include <QJsonDocument>
#include <QJsonObject>
#include <QScreen>
#include <QTemporaryDir>

// The theme path that dconf returns; this definition replaces the one of libmlite
static QString configuredTheme;

QVariant MDConfItem::value() const
{
    return key() == "/nemo/apps/libglacier/themePath" ? QVariant(configuredTheme) : QVariant();
}

// The screen density that dconf returns: 254 dots per inch are 10 pixels per millimeter. The other keys have their
// default, so the values of the machine that runs the test don't matter.
static bool lipstickScreenValues = true;

QVariant MDConfItem::value(const QVariant& def) const
{
    if (lipstickScreenValues && key() == "/lipstick/screen/primary/physicalDotsPerInch") {
        return QVariant(254);
    }
    return def;
}

void Ut_CoreTheme::loadTheme()
{
    Theme* theme = new Theme();

    bool loadTheme = theme->loadTheme(QString(SOURCE_DIR) + "/tests/ut_coreTheme/testTheme.json");
    QCOMPARE(true, loadTheme);
    delete (theme);
}

void Ut_CoreTheme::loadThemeFail()
{
    Theme* theme = new Theme();

    bool loadTheme = theme->loadTheme(QString(SOURCE_DIR) + "/tests/ut_coreTheme/missingTheme.json");
    QCOMPARE(false, loadTheme);
    delete (theme);
}

void Ut_CoreTheme::checkThemeValues()
{
    Theme* theme = new Theme();

    theme->loadTheme(QString(SOURCE_DIR) + "/tests/ut_coreTheme/testTheme.json");
    QCOMPARE(1, theme->itemWidthExtraLarge());
    QCOMPARE(2, theme->itemWidthLarge());
    QCOMPARE(3, theme->itemWidthMedium());
    QCOMPARE(4, theme->itemWidthSmall());
    QCOMPARE(5, theme->itemWidthExtraSmall());
    QCOMPARE(6, theme->itemHeightHuge());
    QCOMPARE(7, theme->itemHeightExtraLarge());
    QCOMPARE(8, theme->itemHeightLarge());
    QCOMPARE(9, theme->itemHeightMedium());
    QCOMPARE(10, theme->itemHeightSmall());
    QCOMPARE(11, theme->itemHeightExtraSmall());
    QCOMPARE(12, theme->itemSpacingHuge());
    QCOMPARE(13, theme->itemSpacingLarge());
    QCOMPARE(14, theme->itemSpacingMedium());
    QCOMPARE(15, theme->itemSpacingSmall());
    QCOMPARE(16, theme->itemSpacingExtraSmall());
    QCOMPARE(17, theme->fontSizeExtraLarge());
    QCOMPARE(18, theme->fontSizeLarge());
    QCOMPARE(19, theme->fontSizeMedium());
    QCOMPARE(20, theme->fontSizeSmall());
    QCOMPARE(21, theme->fontSizeTiny());
    QCOMPARE(22, theme->fontWeightLarge());
    QCOMPARE(23, theme->fontWeightMedium());
    // The font file AwesomeFont does not exist, so the theme keeps its font
    QCOMPARE(theme->fontPath(), QString());
    QCOMPARE("#000000", theme->accentColor());
    QCOMPARE("#111111", theme->fillColor());
    QCOMPARE("#222222", theme->fillDarkColor());
    QCOMPARE("#333333", theme->textColor());
    QCOMPARE("#444444", theme->backgroundColor());
    QCOMPARE("#555555", theme->backgroundAccentColor());
    QCOMPARE("#666666", theme->destructiveColor());
    QCOMPARE(1, theme->dpScaleFactor());
    QCOMPARE(10, theme->mmScaleFactor());
    delete (theme);
}

// With an output scale of 2 the app has a device pixel ratio of 2 and lays out in logical pixels: the sizes are
// halved, so the app looks the same as on an unscaled screen. ctest runs this also with QT_SCALE_FACTOR=2.
void Ut_CoreTheme::sizesFollowDevicePixelRatio()
{
    const qreal pixelRatio = QGuiApplication::primaryScreen()->devicePixelRatio();
    if (qEnvironmentVariable("QT_SCALE_FACTOR") == "2") {
        QCOMPARE(pixelRatio, 2.0);
    }

    Theme theme;
    theme.loadTheme(QString(SOURCE_DIR) + "/tests/ut_coreTheme/testTheme.json");
    QCOMPARE(theme.itemWidthLarge(), 2 / pixelRatio);
    QCOMPARE(theme.itemHeightLarge(), 8 / pixelRatio);
    QCOMPARE(theme.itemSpacingSmall(), 15 / pixelRatio);
    QCOMPARE(theme.fontSizeExtraLarge(), int(17 / pixelRatio));
    QCOMPARE(theme.dp(10), 10 / pixelRatio);
    QCOMPARE(theme.mm(1), 10 / pixelRatio);
    QCOMPARE(theme.mmScaleFactor(), 10 / pixelRatio);
    // Not sizes: the fine tuning and the font weight stay
    QCOMPARE(theme.dpScaleFactor(), 1);
    QCOMPARE(theme.fontWeightLarge(), 22);
}

// Without the values of lipstick in dconf (no session bus in a CI container), mm() follows the density of the screen
void Ut_CoreTheme::mmWithoutLipstickValues()
{
    lipstickScreenValues = false;
    Theme theme;
    lipstickScreenValues = true;

    const float dotsPerMillimeter = QGuiApplication::primaryScreen()->physicalDotsPerInch() / 25.4;
    QVERIFY(dotsPerMillimeter > 1);
    QCOMPARE(theme.mm(1), dotsPerMillimeter);
    QCOMPARE(theme.mmScaleFactor(), dotsPerMillimeter);
}

void Ut_CoreTheme::fontPathOfExistingFile()
{
    QTemporaryDir dir;
    QFile font(dir.filePath("font.ttf"));
    QVERIFY(font.open(QIODevice::WriteOnly));
    font.close();
    QFile file(dir.filePath("font.json"));
    QVERIFY(file.open(QIODevice::WriteOnly));
    file.write(QJsonDocument(QJsonObject { { "fontPath", font.fileName() } }).toJson());
    file.close();

    Theme theme;
    QCOMPARE(theme.loadTheme(file.fileName()), true);
    QCOMPARE(theme.fontPath(), font.fileName());
}

// The demo theme of the examples (Buttons page) must define every value of the default theme; a missing key
// becomes 0 and breaks the layout of every app while the demo theme is active.
void Ut_CoreTheme::exampleThemeHasAllKeys()
{
    QFile defaultFile(QString(SOURCE_DIR) + "/src/core/nemo.json");
    QFile exampleFile(QString(SOURCE_DIR) + "/src/core/themes/glacier_orange.json");
    QVERIFY(defaultFile.open(QIODevice::ReadOnly));
    QVERIFY(exampleFile.open(QIODevice::ReadOnly));
    QJsonObject defaultTheme = QJsonDocument::fromJson(defaultFile.readAll()).object();
    QJsonObject exampleTheme = QJsonDocument::fromJson(exampleFile.readAll()).object();

    QVERIFY(!defaultTheme.isEmpty());
    const QStringList keys = defaultTheme.keys();
    for (const QString& key : keys) {
        QVERIFY2(exampleTheme.contains(key), qPrintable(key));
    }

    Theme* theme = new Theme();
    QCOMPARE(theme->loadTheme(exampleFile.fileName()), true);
    delete (theme);
}

// QML bindings to Theme only refresh on themeUpdated(), so a theme change must emit it.
void Ut_CoreTheme::themeChangeNotifies()
{
    Theme* theme = new Theme();
    QSignalSpy spy(theme, &Theme::themeUpdated);

    QCOMPARE(theme->loadTheme(QString(SOURCE_DIR) + "/src/core/themes/glacier_orange.json"), true);
    QCOMPARE(spy.count(), 1);
    QCOMPARE(theme->accentColor(), QString("#e66e2a"));

    QCOMPARE(theme->loadTheme(QString(SOURCE_DIR) + "/src/core/nemo.json"), true);
    QCOMPARE(spy.count(), 2);
    QCOMPARE(theme->accentColor(), QString("#0091e5"));
    delete (theme);
}

// A theme that sets only one color keeps the default sizes and the other default colors.
void Ut_CoreTheme::defaultsForMissingKeys()
{
    QTemporaryDir dir;
    QFile file(dir.filePath("color.json"));
    QVERIFY(file.open(QIODevice::WriteOnly));
    file.write("{\"accentColor\": \"#e66e2a\"}");
    file.close();

    Theme theme;
    QSignalSpy dpSpy(&theme, &Theme::dpScaleFactorChanged);
    QCOMPARE(theme.loadTheme(file.fileName()), true);
    QCOMPARE(theme.accentColor(), QString("#e66e2a"));
    QCOMPARE(theme.textColor(), QString("#ffffff"));
    QCOMPARE(theme.destructiveColor(), QString("#e13535"));
    QCOMPARE(theme.itemHeightLarge(), 63);
    QCOMPARE(theme.fontSizeMedium(), 20);
    QCOMPARE(theme.iconSizeLauncher(), 86);
    QCOMPARE(dpSpy.count(), 1);
}

void Ut_CoreTheme::loadInvalidTheme()
{
    QTemporaryDir dir;
    QFile file(dir.filePath("broken.json"));
    QVERIFY(file.open(QIODevice::WriteOnly));
    file.write("{\"accentColor\": ");
    file.close();

    Theme theme;
    const QString path = theme.themePath();
    QCOMPARE(theme.loadTheme(file.fileName()), false);
    QCOMPARE(theme.themePath(), path);
    QCOMPARE(theme.accentColor(), QString("#0091e5"));
}

void Ut_CoreTheme::configuredThemeAtStartup()
{
    configuredTheme = QString(SOURCE_DIR) + "/src/core/themes/glacier_orange.json";
    Theme theme;
    configuredTheme.clear();
    QCOMPARE(theme.accentColor(), QString("#e66e2a"));
}

void Ut_CoreTheme::colorToTheme_data()
{
    QTest::addColumn<QColor>("color");
    QTest::newRow("default calendar") << QColor("#0000ff");
    QTest::newRow("dark blue") << QColor("#000080");
    QTest::newRow("red") << QColor("#ff0000");
    QTest::newRow("yellow") << QColor("#ffff00");
    QTest::newRow("green") << QColor("#00ff00");
    QTest::newRow("magenta") << QColor("#ff00ff");
}

// The hue stays about the same, and the color is no longer as strong as a pure color
void Ut_CoreTheme::colorToTheme()
{
    QFETCH(QColor, color);
    Theme theme;
    const QColor tuned = theme.colorToTheme(color);
    QVERIFY(tuned.isValid());
    QVERIFY(tuned != color);
    const int difference = qAbs(tuned.hslHue() - color.hslHue());
    QVERIFY2(qMin(difference, 360 - difference) < 25, qPrintable(tuned.name()));
    QVERIFY2(tuned.hslSaturationF() < 1, qPrintable(tuned.name()));
    // White text is readable on the color, and the color is visible on the black background
    QVERIFY2(tuned.lightnessF() > 0.3 && tuned.lightnessF() < 0.7, qPrintable(tuned.name()));
}

void Ut_CoreTheme::colorToThemeKeepsAccentAndGray()
{
    Theme theme;
    QCOMPARE(theme.colorToTheme(QColor(theme.accentColor())).name(), theme.accentColor());
    QCOMPARE(theme.colorToTheme(QColor()).name(), theme.accentColor());
    QVERIFY(theme.colorToTheme(QColor("#808080")).hslSaturationF() < 0.02);
    QVERIFY(theme.colorToTheme(QColor("#0000ff")) != theme.colorToTheme(QColor("#000080")));
    QCOMPARE(theme.colorToTheme(QColor(0, 0, 255, 128)).alpha(), 128);
}

void Ut_CoreTheme::colorToThemeFollowsTheme()
{
    Theme theme;
    const QColor before = theme.colorToTheme(QColor("#0000ff"));
    QVERIFY(theme.loadTheme(QString(SOURCE_DIR) + "/src/core/themes/glacier_orange.json"));
    QVERIFY(theme.colorToTheme(QColor("#0000ff")) != before);
    QCOMPARE(theme.colorToTheme(QColor("#e66e2a")).name(), QString("#e66e2a"));
}

void Ut_CoreTheme::textColorOn_data()
{
    QTest::addColumn<QColor>("background");
    QTest::addColumn<QColor>("text");
    QTest::newRow("blue") << QColor("#0000ff") << QColor("#ffffff");
    QTest::newRow("yellow") << QColor("#ffff00") << QColor("#000000");
    QTest::newRow("yellow in the theme") << Theme().colorToTheme(QColor("#ffff00")) << QColor("#000000");
    QTest::newRow("blue in the theme") << Theme().colorToTheme(QColor("#0000ff")) << QColor("#ffffff");
    QTest::newRow("white") << QColor("#ffffff") << QColor("#000000");
    QTest::newRow("black") << QColor("#000000") << QColor("#ffffff");
}

void Ut_CoreTheme::textColorOn()
{
    QFETCH(QColor, background);
    QFETCH(QColor, text);
    QCOMPARE(Theme().textColorOn(background), text);
}

QTEST_MAIN(Ut_CoreTheme)
