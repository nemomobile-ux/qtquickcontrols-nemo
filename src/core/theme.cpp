/*
 * Copyright (C) 2018-2025 Chupligin Sergey <neochapay@gmail.com>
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

#include "theme.h"
#include "logging.h"

#include <MDConfItem>
#include <QFile>
#include <QGuiApplication>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQmlEngine>
#include <QScreen>
#include <cmath>

static Theme* themeInstance = 0;
static const qreal MillimetersPerInch = 25.4;

Theme::Theme(QObject* parent)
    : QObject(parent)
{
#ifndef UNIT_TEST
    // All sizes we get from LipstickSettings::exportScreenProperties()
    auto* physicalDotsPerInchConf = new MDConfItem("/lipstick/screen/primary/physicalDotsPerInch", this);
    if (physicalDotsPerInchConf->value().isNull()) {
        QScreen* primaryScreen = QGuiApplication::primaryScreen();
        if (primaryScreen) {
            physicalDotsPerInchConf->set(primaryScreen->physicalDotsPerInch());
            physicalDotsPerInchConf->sync();
        }
    }
    connect(physicalDotsPerInchConf, &MDConfItem::valueChanged, this, &Theme::setThemeValues);
#endif

    m_dpScaleFactorValue = new MDConfItem(QStringLiteral("/nemo/apps/libglacier/dpScaleFactor"), this);
    updateScaleFactors();

    loadDefaultValue();

    m_themeValue = new MDConfItem(QStringLiteral("/nemo/apps/libglacier/themePath"), this);
    m_theme = m_themeValue->value().toString();

    connect(m_themeValue, &MDConfItem::valueChanged, this, &Theme::themeValueChanged);
    connect(m_dpScaleFactorValue, &MDConfItem::valueChanged, this, &Theme::setThemeValues);

    m_windowAnimationValue = new MDConfItem(QStringLiteral("/home/glacier/homeScreen/windowAnimation"), this);
    connect(m_windowAnimationValue, &MDConfItem::valueChanged, this, &Theme::windowAnimationChanged);

    if (!m_theme.isEmpty()) {
        setThemeValues();
    }
}

QObject* Theme::qmlInstance(QQmlEngine* engine, QJSEngine* scriptEngine)
{
    Q_UNUSED(engine);
    Q_UNUSED(scriptEngine);
    if (!themeInstance) {
        themeInstance = new Theme();
        QQmlEngine::setObjectOwnership(themeInstance, QQmlEngine::CppOwnership);
    }
    return themeInstance;
}

bool Theme::loadTheme(QString fileName)
{
    QFile themeFile(fileName);
    if (fileName.isEmpty()) {
        qCWarning(lcNemoControlsCoreLog) << "Theme file is empty";
        return false;
    }

    if (!themeFile.exists()) {
        qCDebug(lcNemoControlsCoreLog) << "Theme file " << fileName << " not found";
        return false;
    }

    if (themeFile.size() == 0) {
        qCDebug(lcNemoControlsCoreLog) << "Theme file " << fileName << " is empty";
        return false;
    }
    if (!themeFile.open(QIODevice::ReadOnly) || !QJsonDocument::fromJson(themeFile.readAll()).isObject()) {
        qCWarning(lcNemoControlsCoreLog) << "Theme file " << fileName << " is not valid";
        return false;
    }
    if (fileName != m_theme) {
#ifndef UNIT_TEST
        m_themeValue->set(fileName);
#endif
        m_theme = fileName;
        setThemeValues();
    }
    return true;
}

float Theme::dp(float value)
{
    return value * m_sizeFactor;
}

float Theme::mm(float value)
{
    return value * m_mmScaleFactor;
}

namespace {
// Color in OKLCH (https://bottosson.github.io/posts/oklab/). Colors with the same lightness look equally light there.
// In HSL, yellow looks much lighter than blue with the same lightness.
struct Oklch {
    double lightness;
    double chroma;
    double hue;
};

double toLinear(double value)
{
    return value <= 0.04045 ? value / 12.92 : std::pow((value + 0.055) / 1.055, 2.4);
}

double fromLinear(double value)
{
    return value <= 0.0031308 ? value * 12.92 : 1.055 * std::pow(value, 1 / 2.4) - 0.055;
}

Oklch toOklch(const QColor& color)
{
    const double red = toLinear(color.redF());
    const double green = toLinear(color.greenF());
    const double blue = toLinear(color.blueF());
    const double l = std::cbrt(0.4122214708 * red + 0.5363325363 * green + 0.0514459929 * blue);
    const double m = std::cbrt(0.2119034982 * red + 0.6806995451 * green + 0.1073969566 * blue);
    const double s = std::cbrt(0.0883024619 * red + 0.2817188376 * green + 0.6299787005 * blue);
    const double a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s;
    const double b = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s;
    return { 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s, std::hypot(a, b), std::atan2(b, a) };
}

// Returns an invalid color if the screen can't show it
QColor fromOklch(const Oklch& color)
{
    const double a = color.chroma * std::cos(color.hue);
    const double b = color.chroma * std::sin(color.hue);
    const double l = std::pow(color.lightness + 0.3963377774 * a + 0.2158037573 * b, 3);
    const double m = std::pow(color.lightness - 0.1055613458 * a - 0.0638541728 * b, 3);
    const double s = std::pow(color.lightness - 0.0894841775 * a - 1.2914855480 * b, 3);
    const double red = 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s;
    const double green = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s;
    const double blue = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s;
    const double tolerance = 0.001;
    if (qMin(red, qMin(green, blue)) < -tolerance || qMax(red, qMax(green, blue)) > 1 + tolerance) {
        return QColor();
    }
    return QColor::fromRgbF(fromLinear(qBound(0.0, red, 1.0)), fromLinear(qBound(0.0, green, 1.0)),
        fromLinear(qBound(0.0, blue, 1.0)));
}
}

/*!
 * Keeps the hue of the color and takes the tone, which is the lightness and the strength, from the accent color.
 * A quarter of the difference in lightness stays, so that dark blue and light blue are still two colors. A color
 * never gets stronger: gray stays gray. The accent color itself does not change.
 */
QColor Theme::colorToTheme(const QColor& color) const
{
    if (!color.isValid()) {
        return QColor(m_accentColor);
    }

    const double keptLightness = 0.25;
    // With a gray accent color, the colors can still be told apart
    const double minimumChroma = 0.1;

    const Oklch accent = toOklch(QColor(m_accentColor));
    Oklch tuned = toOklch(color);
    tuned.lightness = accent.lightness + keptLightness * (tuned.lightness - accent.lightness);
    tuned.chroma = qMin(tuned.chroma, qMax(accent.chroma, minimumChroma));

    QColor result = fromOklch(tuned);
    while (!result.isValid() && tuned.chroma > 0) {
        tuned.chroma = qMax(0.0, tuned.chroma - 0.002);
        result = fromOklch(tuned);
    }
    result.setAlphaF(color.alphaF());
    return result;
}

QColor Theme::textColorOn(const QColor& background) const
{
    const double luma = 0.299 * background.redF() + 0.587 * background.greenF() + 0.114 * background.blueF();
    return luma > 0.5 ? QColor(Qt::black) : QColor(Qt::white);
}

void Theme::updateScaleFactors()
{
    m_dpScaleFactor = m_dpScaleFactorValue->value("1").toFloat();

    // The compositor scales the output (wl_output scale 2 on a phone): an app gets a device pixel ratio of 2 and
    // lays out in logical pixels. The theme sizes are in the pixels of an unscaled screen, so divide them: the app
    // looks the same at every output scale. dpScaleFactor stays the fine tuning.
    QScreen* screen = QGuiApplication::primaryScreen();
    const qreal pixelRatio = screen ? screen->devicePixelRatio() : 1.0;
    m_sizeFactor = m_dpScaleFactor / pixelRatio;

    // The density of the screen in physical pixels (LipstickSettings::exportScreenProperties()), also divided.
    // Without dconf (no session bus) the screen of the app tells it, in logical pixels.
    const qreal screenDpi = screen ? screen->physicalDotsPerInch() * pixelRatio : 1.0;
    const qreal dpi = MDConfItem("/lipstick/screen/primary/physicalDotsPerInch").value(screenDpi).toReal();
    m_mmScaleFactor = dpi / MillimetersPerInch / pixelRatio;
}

void Theme::setThemeValues()
{
    updateScaleFactors();

    emit dpScaleFactorChanged();
    emit mmScaleFactorChanged();

    // Values that the theme does not set
    loadDefaultValue();

    QString themeJsonString;

    QFile themeFile(m_theme);
    if (!themeFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        qCWarning(lcNemoControlsCoreLog) << "Can't open theme file" << m_theme;
        emit themeUpdated();
        return;
    }
    themeJsonString = themeFile.readAll();
    themeFile.close();

    QJsonDocument t = QJsonDocument::fromJson(themeJsonString.toUtf8());
    QJsonObject theme = t.object();

    m_iconSizeLauncher = theme.value("iconSizeLauncher").toDouble(m_iconSizeLauncher);
    m_itemWidthExtraLarge = floor(theme.value("itemWidthExtraLarge").toDouble(m_itemWidthExtraLarge));
    m_itemWidthLarge = floor(theme.value("itemWidthLarge").toDouble(m_itemWidthLarge));
    m_itemWidthMedium = floor(theme.value("itemWidthMedium").toDouble(m_itemWidthMedium));
    m_itemWidthSmall = floor(theme.value("itemWidthSmall").toDouble(m_itemWidthSmall));
    m_itemWidthExtraSmall = floor(theme.value("itemWidthExtraSmall").toDouble(m_itemWidthExtraSmall));
    m_itemHeightHuge = floor(theme.value("itemHeightHuge").toDouble(m_itemHeightHuge));
    m_itemHeightExtraLarge = floor(theme.value("itemHeightExtraLarge").toDouble(m_itemHeightExtraLarge));
    m_itemHeightLarge = floor(theme.value("itemHeightLarge").toDouble(m_itemHeightLarge));
    m_itemHeightMedium = floor(theme.value("itemHeightMedium").toDouble(m_itemHeightMedium));
    m_itemHeightSmall = floor(theme.value("itemHeightSmall").toDouble(m_itemHeightSmall));
    m_itemHeightExtraSmall = floor(theme.value("itemHeightExtraSmall").toDouble(m_itemHeightExtraSmall));
    m_itemSpacingHuge = floor(theme.value("itemSpacingHuge").toDouble(m_itemSpacingHuge));
    m_itemSpacingLarge = floor(theme.value("itemSpacingLarge").toDouble(m_itemSpacingLarge));
    m_itemSpacingMedium = floor(theme.value("itemSpacingMedium").toDouble(m_itemSpacingMedium));
    m_itemSpacingSmall = floor(theme.value("itemSpacingSmall").toDouble(m_itemSpacingSmall));
    m_itemSpacingExtraSmall = floor(theme.value("itemSpacingExtraSmall").toDouble(m_itemSpacingExtraSmall));
    m_fontSizeExtraLarge = floor(theme.value("fontSizeExtraLarge").toInt(m_fontSizeExtraLarge));
    m_fontSizeLarge = floor(theme.value("fontSizeLarge").toInt(m_fontSizeLarge));
    m_fontSizeMedium = floor(theme.value("fontSizeMedium").toInt(m_fontSizeMedium));
    m_fontSizeSmall = floor(theme.value("fontSizeSmall").toInt(m_fontSizeSmall));
    m_fontSizeTiny = floor(theme.value("fontSizeTiny").toInt(m_fontSizeTiny));
    m_fontWeightLarge = theme.value("fontWeightLarge").toInt(m_fontWeightLarge);
    m_fontWeightMedium = theme.value("fontWeightMedium").toInt(m_fontWeightMedium);
    m_fontFamily = theme.value("fontFamily").toString(m_fontFamily);
    m_fontStyleName = theme.value("fontStyleName").toString(m_fontStyleName);
    m_accentColor = theme.value("accentColor").toString(m_accentColor);
    m_fillColor = theme.value("fillColor").toString(m_fillColor);
    m_fillDarkColor = theme.value("fillDarkColor").toString(m_fillDarkColor);
    m_textColor = theme.value("textColor").toString(m_textColor);
    m_backgroundColor = theme.value("backgroundColor").toString(m_backgroundColor);
    m_backgroundAccentColor = theme.value("backgroundAccentColor").toString(m_backgroundAccentColor);
    m_destructiveColor = theme.value("destructiveColor").toString(m_destructiveColor);

    if (theme.value("itemWidthExtraLarge").toString().toFloat() != 0 && floor(theme.value("itemWidthExtraLarge").toString().toFloat()) != m_itemWidthExtraLarge) {
        m_itemWidthExtraLarge = floor(theme.value("itemWidthExtraLarge").toString().toFloat() * m_dpScaleFactor);
    }

    if (theme.value("itemWidthLarge").toString().toFloat() != 0 && floor(theme.value("itemWidthLarge").toString().toFloat()) != m_itemWidthLarge) {
        m_itemWidthLarge = floor(theme.value("itemWidthLarge").toString().toFloat() * m_dpScaleFactor);
    }
    if (theme.value("itemWidthMedium").toString().toFloat() != 0 && floor(theme.value("itemWidthMedium").toString().toFloat()) != m_itemWidthMedium) {
        m_itemWidthMedium = floor(theme.value("itemWidthMedium").toString().toFloat() * m_dpScaleFactor);
    }
    if (theme.value("itemWidthSmall").toString().toFloat() != 0 && floor(theme.value("itemWidthSmall").toString().toFloat()) != m_itemWidthSmall) {
        m_itemWidthSmall = floor(theme.value("itemWidthSmall").toString().toFloat() * m_dpScaleFactor);
    }
    if (theme.value("itemWidthExtraSmall").toString().toFloat() != 0 && floor(theme.value("itemWidthExtraSmall").toString().toFloat()) != m_itemWidthExtraSmall) {
        m_itemWidthExtraSmall = floor(theme.value("itemWidthExtraSmall").toString().toFloat() * m_dpScaleFactor);
    }

    if (theme.value("itemHeightHuge").toString().toFloat() != 0 && floor(theme.value("itemHeightHuge").toString().toFloat()) != m_itemHeightHuge) {
        m_itemHeightHuge = floor(theme.value("itemHeightHuge").toString().toFloat() * m_dpScaleFactor);
    }
    if (theme.value("itemHeightExtraLarge").toString().toFloat() != 0 && floor(theme.value("itemHeightExtraLarge").toString().toFloat()) != m_itemHeightExtraLarge) {
        m_itemHeightExtraLarge = floor(theme.value("itemHeightExtraLarge").toString().toFloat() * m_dpScaleFactor);
    }
    if (theme.value("itemHeightLarge").toString().toFloat() != 0 && floor(theme.value("itemHeightLarge").toString().toFloat()) != m_itemHeightLarge) {
        m_itemHeightLarge = floor(theme.value("itemHeightLarge").toString().toFloat() * m_dpScaleFactor);
    }
    if (theme.value("itemHeightMedium").toString().toFloat() != 0 && floor(theme.value("itemHeightMedium").toString().toFloat()) != m_itemHeightMedium) {
        m_itemHeightMedium = floor(theme.value("itemHeightMedium").toString().toFloat() * m_dpScaleFactor);
    }
    if (theme.value("itemHeightSmall").toString().toFloat() != 0 && floor(theme.value("itemHeightSmall").toString().toFloat()) != m_itemHeightSmall) {
        m_itemHeightSmall = floor(theme.value("itemHeightSmall").toString().toFloat() * m_dpScaleFactor);
    }
    if (theme.value("itemHeightExtraSmall").toString().toFloat() != 0 && floor(theme.value("itemHeightExtraSmall").toString().toFloat()) != m_itemHeightExtraSmall) {
        m_itemHeightExtraSmall = floor(theme.value("itemHeightExtraSmall").toString().toFloat() * m_dpScaleFactor);
    }

    if (theme.value("itemSpacingHuge").toString().toFloat() != 0 && floor(theme.value("itemSpacingHuge").toString().toFloat()) != m_itemSpacingHuge) {
        m_itemSpacingHuge = floor(theme.value("itemSpacingHuge").toString().toFloat() * m_dpScaleFactor);
    }
    if (theme.value("itemSpacingLarge").toString().toFloat() != 0 && floor(theme.value("itemSpacingLarge").toString().toFloat()) != m_itemSpacingLarge) {
        m_itemSpacingLarge = floor(theme.value("itemSpacingLarge").toString().toFloat() * m_dpScaleFactor);
    }
    if (theme.value("itemSpacingMedium").toString().toFloat() != 0 && floor(theme.value("itemSpacingMedium").toString().toFloat()) != m_itemSpacingMedium) {
        m_itemSpacingMedium = floor(theme.value("itemSpacingMedium").toString().toFloat() * m_dpScaleFactor);
    }
    if (theme.value("itemSpacingSmall").toString().toFloat() != 0 && floor(theme.value("itemSpacingSmall").toString().toFloat()) != m_itemSpacingSmall) {
        m_itemSpacingSmall = floor(theme.value("itemSpacingSmall").toString().toFloat() * m_dpScaleFactor);
    }
    if (theme.value("itemSpacingExtraSmall").toString().toFloat() != 0 && floor(theme.value("itemSpacingExtraSmall").toString().toFloat()) != m_itemSpacingExtraSmall) {
        m_itemSpacingExtraSmall = floor(theme.value("itemSpacingExtraSmall").toString().toFloat() * m_dpScaleFactor);
    }

    if (theme.value("fontSizeExtraLarge").toInt() != 0 && floor(theme.value("fontSizeExtraLarge").toInt()) != m_fontSizeExtraLarge) {
        m_fontSizeExtraLarge = floor(theme.value("fontSizeExtraLarge").toInt() * m_dpScaleFactor);
    }
    if (theme.value("fontSizeLarge").toInt() != 0 && floor(theme.value("fontSizeLarge").toInt()) != m_fontSizeLarge) {
        m_fontSizeLarge = floor(theme.value("fontSizeLarge").toInt() * m_dpScaleFactor);
    }
    if (theme.value("fontSizeMedium").toInt() != 0 && floor(theme.value("fontSizeMedium").toInt()) != m_fontSizeMedium) {
        m_fontSizeMedium = floor(theme.value("fontSizeMedium").toInt() * m_dpScaleFactor);
    }
    if (theme.value("fontSizeSmall").toInt() != 0 && floor(theme.value("fontSizeSmall").toInt()) != m_fontSizeSmall) {
        m_fontSizeSmall = floor(theme.value("fontSizeSmall").toInt() * m_dpScaleFactor);
    }
    if (theme.value("fontSizeTiny").toInt() != 0 && floor(theme.value("fontSizeTiny").toInt()) != m_fontSizeTiny) {
        m_fontSizeTiny = floor(theme.value("fontSizeTiny").toInt() * m_dpScaleFactor);
    }
    if (theme.value("fontWeightLarge").toInt() != 0 && theme.value("fontWeightLarge").toInt() != m_fontWeightLarge) {
        m_fontWeightLarge = theme.value("fontWeightLarge").toInt() * m_dpScaleFactor;
    }
    if (theme.value("fontWeightMedium").toInt() != 0 && theme.value("fontWeightMedium").toInt() != m_fontWeightMedium) {
        m_fontWeightMedium = theme.value("fontWeightMedium").toInt() * m_dpScaleFactor;
    }

    if (theme.value("fontPath").toString() != "" && theme.value("fontPath").toString() != m_fontPath) {
        QFile fontFile(theme.value("fontPath").toString());
        if (!fontFile.exists()) {
            qCWarning(lcNemoControlsCoreLog) << "Font file " << fontFile.fileName() << " not found";
        } else {
            m_fontPath = theme.value("fontPath").toString();
        }
    }

    if (theme.value("accentColor").toString() != "" && theme.value("accentColor").toString() != m_accentColor) {
        m_accentColor = theme.value("accentColor").toString();
    }
    if (theme.value("fillColor").toString() != "" && theme.value("fillColor").toString() != m_fillColor) {
        m_fillColor = theme.value("fillColor").toString();
    }
    if (theme.value("fillDarkColor").toString() != "" && theme.value("fillDarkColor").toString() != m_fillDarkColor) {
        m_fillDarkColor = theme.value("fillDarkColor").toString();
    }
    if (theme.value("textColor").toString() != "" && theme.value("textColor").toString() != m_textColor) {
        m_textColor = theme.value("textColor").toString();
    }
    if (theme.value("backgroundColor").toString() != "" && theme.value("backgroundColor").toString() != m_backgroundColor) {
        m_backgroundColor = theme.value("backgroundColor").toString();
    }
    if (theme.value("backgroundAccentColor").toString() != "" && theme.value("backgroundAccentColor").toString() != m_backgroundAccentColor) {
        m_backgroundAccentColor = theme.value("backgroundAccentColor").toString();
    }

    emit themeUpdated();
}

void Theme::themeValueChanged()
{
    QString themePath = m_themeValue->value().toString();
    if (!themePath.isEmpty() && QFile::exists(themePath)) {
        m_theme = themePath;
        setThemeValues();
    }
}

void Theme::loadDefaultValue()
{
    // Load defaults
    m_iconSizeLauncher = 86;

    m_itemWidthExtraLarge = 450;
    m_itemWidthLarge = 320;
    m_itemWidthMedium = 240;
    m_itemWidthSmall = 120;
    m_itemWidthExtraSmall = 72;

    m_itemHeightHuge = 80;
    m_itemHeightExtraLarge = 75;
    m_itemHeightLarge = 63;
    m_itemHeightMedium = 50;
    m_itemHeightSmall = 40;
    m_itemHeightExtraSmall = 32;

    m_itemSpacingHuge = 48;
    m_itemSpacingLarge = 24;
    m_itemSpacingMedium = 18;
    m_itemSpacingSmall = 14;
    m_itemSpacingExtraSmall = 12;

    m_fontSizeExtraLarge = 44;
    m_fontSizeLarge = 24;
    m_fontSizeMedium = 20;
    m_fontSizeSmall = 18;
    m_fontSizeTiny = 14;
    m_fontWeightLarge = 63;
    m_fontWeightMedium = 25;
    m_fontFamily = "OpenSans";
    m_fontStyleName = "Regular";

    m_accentColor = "#0091e5";
    m_fillColor = "#474747";
    m_fillDarkColor = "#313131";
    m_textColor = "#ffffff";
    m_backgroundColor = "#000000";
    m_backgroundAccentColor = "#ffffff";
    m_destructiveColor = "#e13535";
}

float Theme::mmScaleFactor() const
{
    return m_mmScaleFactor;
}

float Theme::dpScaleFactor() const
{
    return m_dpScaleFactor;
}
