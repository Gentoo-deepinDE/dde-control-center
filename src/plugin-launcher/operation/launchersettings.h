// SPDX-FileCopyrightText: 2026 UnionTech Software Technology Co., Ltd.
//
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <QObject>

namespace Dtk::Core {
class DConfig;
}

class LauncherSettings : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool fullscreenVerticalScroll READ fullscreenVerticalScroll WRITE setFullscreenVerticalScroll NOTIFY fullscreenVerticalScrollChanged)
    Q_PROPERTY(int fullscreenSortMode READ fullscreenSortMode WRITE setFullscreenSortMode NOTIFY fullscreenSortModeChanged)
    Q_PROPERTY(int windowedSortMode READ windowedSortMode WRITE setWindowedSortMode NOTIFY windowedSortModeChanged)

public:
    explicit LauncherSettings(QObject *parent = nullptr);

    bool fullscreenVerticalScroll() const { return m_fullscreenVerticalScroll; }
    void setFullscreenVerticalScroll(bool vertical);

    int fullscreenSortMode() const { return m_fullscreenSortMode; }
    void setFullscreenSortMode(int mode);

    int windowedSortMode() const { return m_windowedSortMode; }
    void setWindowedSortMode(int mode);

signals:
    void fullscreenVerticalScrollChanged();
    void fullscreenSortModeChanged();
    void windowedSortModeChanged();

private:
    static int normalizedFullscreenSortMode(int mode);
    static int normalizedWindowedSortMode(int mode);
    void loadFromConfig();

    Dtk::Core::DConfig *m_config = nullptr;
    bool m_fullscreenVerticalScroll = false;
    int m_fullscreenSortMode = 0;
    int m_windowedSortMode = 2;
};
