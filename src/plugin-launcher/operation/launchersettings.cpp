// SPDX-FileCopyrightText: 2026 UnionTech Software Technology Co., Ltd.
//
// SPDX-License-Identifier: GPL-3.0-or-later

#include "launchersettings.h"
#include "dccfactory.h"

#include <DConfig>
#include <QDebug>
#include <QLoggingCategory>

Q_LOGGING_CATEGORY(logLauncherSettings, "org.deepin.dde.control-center.launcher")

namespace {
constexpr auto AppId = "org.deepin.dde.shell";
constexpr auto ConfigName = "org.deepin.ds.launchpad";
constexpr auto FullscreenVerticalScrollKey = "fullscreenVerticalScroll";
constexpr auto FullscreenSortModeKey = "fullscreenSortMode";
constexpr auto CategoryTypeKey = "categoryType";
}

LauncherSettings::LauncherSettings(QObject *parent)
    : QObject(parent)
{
    m_config = Dtk::Core::DConfig::create(AppId, ConfigName, QString(), this);
    if (!m_config || !m_config->isValid()) {
        qCWarning(logLauncherSettings) << "Launchpad DConfig unavailable, using in-memory defaults";
        return;
    }

    loadFromConfig();
    connect(m_config, &Dtk::Core::DConfig::valueChanged, this, [this](const QString &key) {
        if (key == QLatin1String(FullscreenVerticalScrollKey)) {
            const bool vertical = m_config->value(FullscreenVerticalScrollKey, false).toBool();
            if (vertical != m_fullscreenVerticalScroll) {
                m_fullscreenVerticalScroll = vertical;
                emit fullscreenVerticalScrollChanged();
            }
        } else if (key == QLatin1String(FullscreenSortModeKey)) {
            const int mode = normalizedFullscreenSortMode(m_config->value(FullscreenSortModeKey, 0).toInt());
            if (mode != m_fullscreenSortMode) {
                m_fullscreenSortMode = mode;
                emit fullscreenSortModeChanged();
            }
        } else if (key == QLatin1String(CategoryTypeKey)) {
            const int mode = normalizedWindowedSortMode(m_config->value(CategoryTypeKey, 2).toInt());
            if (mode != m_windowedSortMode) {
                m_windowedSortMode = mode;
                emit windowedSortModeChanged();
            }
        }
    });
}

int LauncherSettings::normalizedFullscreenSortMode(int mode)
{
    return (mode >= 0 && mode <= 2) ? mode : 0;
}

int LauncherSettings::normalizedWindowedSortMode(int mode)
{
    return (mode >= 0 && mode <= 2) ? mode : 2;
}

void LauncherSettings::loadFromConfig()
{
    m_fullscreenVerticalScroll = m_config->value(FullscreenVerticalScrollKey, false).toBool();
    m_fullscreenSortMode = normalizedFullscreenSortMode(m_config->value(FullscreenSortModeKey, 0).toInt());
    m_windowedSortMode = normalizedWindowedSortMode(m_config->value(CategoryTypeKey, 2).toInt());
}

void LauncherSettings::setFullscreenVerticalScroll(bool vertical)
{
    if (m_fullscreenVerticalScroll == vertical)
        return;
    m_fullscreenVerticalScroll = vertical;
    if (m_config && m_config->isValid())
        m_config->setValue(FullscreenVerticalScrollKey, vertical);
    emit fullscreenVerticalScrollChanged();
}

void LauncherSettings::setFullscreenSortMode(int mode)
{
    mode = normalizedFullscreenSortMode(mode);
    if (m_fullscreenSortMode == mode)
        return;
    m_fullscreenSortMode = mode;
    if (m_config && m_config->isValid())
        m_config->setValue(FullscreenSortModeKey, mode);
    emit fullscreenSortModeChanged();
}

void LauncherSettings::setWindowedSortMode(int mode)
{
    mode = normalizedWindowedSortMode(mode);
    if (m_windowedSortMode == mode)
        return;
    m_windowedSortMode = mode;
    if (m_config && m_config->isValid())
        m_config->setValue(CategoryTypeKey, mode);
    emit windowedSortModeChanged();
}

DCC_FACTORY_CLASS(LauncherSettings)

#include "launchersettings.moc"
