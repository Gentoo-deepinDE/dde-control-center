//SPDX-FileCopyrightText: 2024 - 2026 UnionTech Software Technology Co., Ltd.
//
//SPDX-License-Identifier: GPL-3.0-or-later

#include "x11worker.h"
#include "operation/personalizationexport.hpp"
#include "operation/personalizationworker.h"

#include <QLoggingCategory>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QTimer>
#include <QSettings>
#include <QStandardPaths>
#include <QDBusConnection>
#include <QDBusMessage>
#include <DConfig>
#include <DGuiApplicationHelper>

DCORE_USE_NAMESPACE
Q_LOGGING_CATEGORY(DdcPersonnalizationX11Worker, "dcc-personalization-X11-woker")

constexpr auto ORG_KDE_KWIN_DECORATION = "org.kde.kwin.decoration";
constexpr auto ORG_KDE_KWIN_DECORATION_TITLEBAR = "org.kde.kwin.decoration.titlebar";
constexpr auto ORG_KDE_KWIN_DECORATION_APPMENU = "org.kde.kwin.decoration.appmenu";
constexpr auto TITLE_BAR_HEIGHT_KEY = "titlebarHeight";
constexpr auto GLOBAL_MENU_KEY = "global-menu";
constexpr auto DEFAULT_TITLE_BAR_HEIGHT_KEY = "defaultTitlebarHeight";
constexpr auto WINDOW_EFFECT_TYPE_KEY = "user_type";
constexpr auto ORG_KDE_KWIN = "org.kde.kwin";
constexpr auto ORG_KDE_KWIN_COMPOSITING = "org.kde.kwin.compositing";
constexpr auto EffectMoveWindowArg = "kwin4_effect_translucency";
constexpr auto EffectWobblyWindowsArg = "wobblywindows";
constexpr auto EffectCloseShatterArg = "fallapart";
constexpr auto EffectMiniLampArg = "magiclamp";
constexpr auto EffectMiniScaleArg = "kwin4_effect_scale";

X11Worker::X11Worker(PersonalizationModel *model, QObject *parent)
    : PersonalizationWorker(model, parent)
    , m_kwinTitleBarConfig(DConfig::create(ORG_KDE_KWIN_DECORATION, ORG_KDE_KWIN_DECORATION_TITLEBAR, "", this))
    , m_kwinCompositingConfig(DConfig::create(ORG_KDE_KWIN, ORG_KDE_KWIN_COMPOSITING, "", this))

{
    connect(m_kwinTitleBarConfig, &DConfig::valueChanged, this, &X11Worker::onKWinConfigChanged);
    connect(m_kwinCompositingConfig, &DConfig::valueChanged, this, &X11Worker::onKWinConfigChanged);

    if (Dtk::Gui::DGuiApplicationHelper::isXWindowPlatform()) {
        m_kwinAppMenuConfig = DConfig::create(ORG_KDE_KWIN_DECORATION, ORG_KDE_KWIN_DECORATION_APPMENU, "", this);
        if (m_kwinAppMenuConfig && m_kwinAppMenuConfig->isValid()) {
            qCDebug(DdcPersonnalizationX11Worker) << "KWin appmenu DConfig is valid";
            connect(m_kwinAppMenuConfig, &DConfig::valueChanged, this, &X11Worker::onKWinConfigChanged);
        } else {
            delete m_kwinAppMenuConfig;
            m_kwinAppMenuConfig = nullptr;
            qCWarning(DdcPersonnalizationX11Worker) << "KWin appmenu DConfig is invalid, hide global menu setting:"
                                                   << ORG_KDE_KWIN_DECORATION << ORG_KDE_KWIN_DECORATION_APPMENU;
        }
    } else {
        qCDebug(DdcPersonnalizationX11Worker) << "Skip KWin appmenu DConfig initialization on non-X11 platform";
    }
    m_model->setGlobalMenuSupported(m_kwinAppMenuConfig != nullptr);
}

void X11Worker::active()
{
    PersonalizationWorker::active();
    onTitleHeightChanged();
    if (m_kwinAppMenuConfig) {
        onGlobalMenuChanged();
    }
    int windowEffectType = m_kwinCompositingConfig->value(WINDOW_EFFECT_TYPE_KEY).toInt();
    m_model->setWindowEffectType(windowEffectType);
    m_personalizationDBusProxy->isEffectLoaded(EffectMiniLampArg, this, SLOT(onMiniEffectChanged(bool)));
    m_model->setIsMoveWindow(m_personalizationDBusProxy->isEffectLoaded(EffectMoveWindowArg));
    m_model->setIsWobblyWindows(m_personalizationDBusProxy->isEffectLoaded(EffectWobblyWindowsArg));
    m_model->setIsCloseShatter(m_personalizationDBusProxy->isEffectLoaded(EffectCloseShatterArg));
    readWindowAvoidanceConfig();

    loadSupportedEffects();
}

void X11Worker::readWindowAvoidanceConfig()
{
    const QString path = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
        + QStringLiteral("/kwinrc");
    QSettings settings(path, QSettings::IniFormat);
    settings.beginGroup(QStringLiteral("Windows"));
    bool stacked = settings.value(QStringLiteral("WindowStackedAvoidance"), true).toBool();
    bool push = settings.value(QStringLiteral("WindowCollisionPush"), false).toBool();
    bool front = settings.value(QStringLiteral("WindowSlideFront"), false).toBool();
    bool back = settings.value(QStringLiteral("WindowSlideBack"), false).toBool();
    settings.endGroup();
    if (front && back)
        front = false;
    if (front || back) {
        stacked = false;
        push = false;
    }
    // Stacked-window avoidance depends on collision push.
    if (stacked && !push) {
        push = true;
        writeWindowAvoidanceConfig(stacked, push, front, back);
    }
    m_model->setIsWindowStackedAvoidance(stacked);
    m_model->setIsWindowCollisionPush(push);
    m_model->setIsWindowSlideFront(front);
    m_model->setIsWindowSlideBack(back);
}

void X11Worker::writeWindowAvoidanceConfig(bool stackedAvoidance, bool collisionPush,
                                           bool slideFront, bool slideBack)
{
    const QString path = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
        + QStringLiteral("/kwinrc");
    QSettings settings(path, QSettings::IniFormat);
    settings.beginGroup(QStringLiteral("Windows"));
    settings.setValue(QStringLiteral("WindowStackedAvoidance"), stackedAvoidance);
    settings.setValue(QStringLiteral("WindowCollisionPush"), collisionPush);
    settings.setValue(QStringLiteral("WindowSlideFront"), slideFront);
    settings.setValue(QStringLiteral("WindowSlideBack"), slideBack);
    settings.endGroup();
    settings.sync();
    // KWin caches kwinrc; ask it to reparse immediately so X11 avoidance and
    // slide switches take effect without restarting the session.
    const QDBusMessage reconfigure = QDBusMessage::createMethodCall(
        QStringLiteral("org.kde.KWin"), QStringLiteral("/KWin"),
        QStringLiteral("org.kde.KWin"), QStringLiteral("reconfigure"));
    QDBusConnection::sessionBus().asyncCall(reconfigure);
}

void X11Worker::setWindowAvoidance(bool value)
{
    // QML rebinds the master switch when a child switch changes; ignore that
    // echo so enabling one child never forces its sibling on.
    if (value == m_model->getIsWindowAvoidance())
        return;
    bool stacked = m_model->getIsWindowStackedAvoidance();
    bool push = m_model->getIsWindowCollisionPush();
    bool front = m_model->getIsWindowSlideFront();
    bool back = m_model->getIsWindowSlideBack();
    if (value) {
        stacked = true;
        push = true;
        front = false;
        back = false;
    } else {
        stacked = false;
        push = false;
    }
    writeWindowAvoidanceConfig(stacked, push, front, back);
    m_model->setIsWindowStackedAvoidance(stacked);
    m_model->setIsWindowCollisionPush(push);
    m_model->setIsWindowSlideFront(front);
    m_model->setIsWindowSlideBack(back);
}

void X11Worker::setWindowStackedAvoidance(bool value)
{
    if (m_model->getIsWindowStackedAvoidance() == value)
        return;
    bool push = m_model->getIsWindowCollisionPush();
    bool front = m_model->getIsWindowSlideFront();
    bool back = m_model->getIsWindowSlideBack();
    if (value) {
        push = true;
        front = false;
        back = false;
    }
    writeWindowAvoidanceConfig(value, push, front, back);
    m_model->setIsWindowStackedAvoidance(value);
    m_model->setIsWindowCollisionPush(push);
    m_model->setIsWindowSlideFront(front);
    m_model->setIsWindowSlideBack(back);
}

void X11Worker::setWindowCollisionPush(bool value)
{
    if (m_model->getIsWindowCollisionPush() == value)
        return;
    bool stacked = m_model->getIsWindowStackedAvoidance();
    bool front = m_model->getIsWindowSlideFront();
    bool back = m_model->getIsWindowSlideBack();
    if (value) {
        front = false;
        back = false;
    } else {
        stacked = false;
    }
    writeWindowAvoidanceConfig(stacked, value, front, back);
    m_model->setIsWindowStackedAvoidance(stacked);
    m_model->setIsWindowCollisionPush(value);
    m_model->setIsWindowSlideFront(front);
    m_model->setIsWindowSlideBack(back);
}

void X11Worker::setWindowSlideFront(bool value)
{
    if (m_model->getIsWindowSlideFront() == value)
        return;
    bool stacked = m_model->getIsWindowStackedAvoidance();
    bool push = m_model->getIsWindowCollisionPush();
    bool back = m_model->getIsWindowSlideBack();
    if (value) {
        stacked = false;
        push = false;
        back = false;
    }
    writeWindowAvoidanceConfig(stacked, push, value, back);
    m_model->setIsWindowStackedAvoidance(stacked);
    m_model->setIsWindowCollisionPush(push);
    m_model->setIsWindowSlideFront(value);
    m_model->setIsWindowSlideBack(back);
}

void X11Worker::setWindowSlideBack(bool value)
{
    if (m_model->getIsWindowSlideBack() == value)
        return;
    bool stacked = m_model->getIsWindowStackedAvoidance();
    bool push = m_model->getIsWindowCollisionPush();
    bool front = m_model->getIsWindowSlideFront();
    if (value) {
        stacked = false;
        push = false;
        front = false;
    }
    writeWindowAvoidanceConfig(stacked, push, front, value);
    m_model->setIsWindowStackedAvoidance(stacked);
    m_model->setIsWindowCollisionPush(push);
    m_model->setIsWindowSlideFront(front);
    m_model->setIsWindowSlideBack(value);
}

void X11Worker::loadSupportedEffects()
{
    const QStringList effectNames = {EffectMiniLampArg, EffectMiniScaleArg, EffectMoveWindowArg, EffectWobblyWindowsArg, EffectCloseShatterArg};
    for (const QString &effectName : effectNames) {
        auto *watcher = new QDBusPendingCallWatcher(
            m_personalizationDBusProxy->isEffectSupportedAsync(effectName), this);

        connect(watcher, &QDBusPendingCallWatcher::finished, this,
                [this, watcher, effectName] {
            const QDBusPendingReply<bool> reply = *watcher;
            QStringList supportEffects = m_model->supportEffects();
            if (reply.isValid() && !reply.isError() && reply.value()) {
                if (!supportEffects.contains(effectName)) {
                    supportEffects.append(effectName);
                }
            } else {
                supportEffects.removeAll(effectName);
            }
            m_model->setSupportEffects(supportEffects);

            watcher->deleteLater();
        });
    }
}

void X11Worker::setTitleBarHeight(int value)
{
    if (m_kwinTitleBarConfig->value(TITLE_BAR_HEIGHT_KEY).toInt() != value) {
        m_kwinTitleBarConfig->setValue(TITLE_BAR_HEIGHT_KEY, value);
    }
}

void X11Worker::setGlobalMenu(bool value)
{
    if (!m_kwinAppMenuConfig) {
        qCWarning(DdcPersonnalizationX11Worker) << "Ignore setGlobalMenu because KWin appmenu DConfig is invalid:" << value;
        return;
    }
    qCDebug(DdcPersonnalizationX11Worker) << "setGlobalMenu:" << value;
    if (m_kwinAppMenuConfig->value(GLOBAL_MENU_KEY).toBool() != value) {
        m_kwinAppMenuConfig->setValue(GLOBAL_MENU_KEY, value);
    }
}

void X11Worker::setWindowEffect(int value)
{
    qCDebug(DdcPersonnalizationX11Worker) << "windowSwitchWM switch to: " << value;
    m_kwinCompositingConfig->setValue(WINDOW_EFFECT_TYPE_KEY, value);
}

void X11Worker::onKWinConfigChanged(const QString &key)
{
    if (key == TITLE_BAR_HEIGHT_KEY) {
        onTitleHeightChanged();
    } else if (key == GLOBAL_MENU_KEY) {
        onGlobalMenuChanged();
    } else if (key == WINDOW_EFFECT_TYPE_KEY) {
        int value = m_kwinCompositingConfig->value(key).toInt();
        m_model->setWindowEffectType(value);
    }
}

void X11Worker::onTitleHeightChanged()
{
    int titleBarHight = m_kwinTitleBarConfig->value(TITLE_BAR_HEIGHT_KEY).toInt();
    if (titleBarHight < 24 || titleBarHight > 50) {
        titleBarHight = m_kwinTitleBarConfig->value(DEFAULT_TITLE_BAR_HEIGHT_KEY).toInt();
    }
    m_model->setTitleBarHeight(titleBarHight);
}

void X11Worker::onGlobalMenuChanged()
{
    const bool enabled = m_kwinAppMenuConfig->value(GLOBAL_MENU_KEY).toBool();
    qCDebug(DdcPersonnalizationX11Worker) << "KWin global-menu changed:" << enabled;
    m_model->setGlobalMenu(enabled);
}

void X11Worker::onMiniEffectChanged(bool value)
{
    m_model->setMiniEffect(value ? 1 : 0);
}

void X11Worker::setMovedWindowOpacity(bool value)
{
    if (value) {
        m_personalizationDBusProxy->loadEffect(EffectMoveWindowArg);
    } else {
        m_personalizationDBusProxy->unloadEffect(EffectMoveWindowArg);
    }

    //设置kwin接口后, 等待55ms给kwin反应，根据isEffectLoaded返回值确定真实状态
    QTimer::singleShot(55, this, [this] {
        bool isLoaded =  m_personalizationDBusProxy->isEffectLoaded(EffectMoveWindowArg);
        qCDebug(DdcPersonnalizationX11Worker) << "Moved window switch WM, load effect translucency: " << isLoaded;
        m_model->setIsMoveWindow(isLoaded);
    });
}

void X11Worker::setWobblyWindows(bool value)
{
    // The QML switch is bound to the model; ignore the echo when the model
    // already reflects the effect state.
    if (m_model->getIsWobblyWindows() == value)
        return;

    if (value) {
        m_personalizationDBusProxy->loadEffect(EffectWobblyWindowsArg);
    } else {
        m_personalizationDBusProxy->unloadEffect(EffectWobblyWindowsArg);
    }

    // Give KWin a moment to apply the effect, then report the real state.
    QTimer::singleShot(55, this, [this] {
        const bool isLoaded = m_personalizationDBusProxy->isEffectLoaded(EffectWobblyWindowsArg);
        qCDebug(DdcPersonnalizationX11Worker) << "Wobbly windows switch WM, load effect: " << isLoaded;
        m_model->setIsWobblyWindows(isLoaded);
    });
}

void X11Worker::setCloseShatter(bool value)
{
    if (m_model->getIsCloseShatter() == value)
        return;

    if (value) {
        m_personalizationDBusProxy->loadEffect(EffectCloseShatterArg);
    } else {
        m_personalizationDBusProxy->unloadEffect(EffectCloseShatterArg);
    }

    QTimer::singleShot(55, this, [this] {
        const bool isLoaded = m_personalizationDBusProxy->isEffectLoaded(EffectCloseShatterArg);
        qCDebug(DdcPersonnalizationX11Worker) << "Close shatter switch WM, load effect: " << isLoaded;
        m_model->setIsCloseShatter(isLoaded);
    });
}

void X11Worker::setMiniEffect(int effect)
{
    switch (effect) {
    case 0:
        qCDebug(DdcPersonnalizationX11Worker) << EffectMiniScaleArg;
        m_personalizationDBusProxy->unloadEffect(EffectMiniLampArg);
        m_model->setMiniEffect(effect);
        break;
    case 1:
        qCDebug(DdcPersonnalizationX11Worker) << EffectMiniLampArg;
        m_personalizationDBusProxy->loadEffect(EffectMiniLampArg);
        m_model->setMiniEffect(effect);
        break;
    default:
        break;
    }
}

void X11Worker::setWallpaperForMonitor(const QString &screen, const QString &url, PersonalizationExport::WallpaperSetOption option, PersonalizationExport::WallpaperSetType type)
{
    if (type != PersonalizationExport::Type_Image) {
        return;
    }

    if (checkWallpaperLockStatus()) {
        return;
    }

    if (option == PersonalizationExport::Option_Desktop) {
        setBackgroundForMonitor(screen, url);
    } else if (option == PersonalizationExport::Option_Lock) {
        setLockBackForMonitor(screen, url);
    } else if (option == PersonalizationExport::Option_All) {
        setBackgroundForMonitor(screen, url);
        setLockBackForMonitor(screen, url);
    }
}

void X11Worker::setBackgroundForMonitor(const QString &screenName, const QString &url, PersonalizationExport::WallpaperSetType type)
{
    Q_UNUSED(type)
    qCDebug(DdcPersonnalizationX11Worker) << "setMonitorBackground " << screenName << url;
    m_wallpaperWorker->setWantToSetWallpaper(nullptr);
    if (screenName.isEmpty() || url.isEmpty())
        return;

    m_personalizationDBusProxy->SetCurrentWorkspaceBackgroundForMonitor(url, screenName);
}

void X11Worker::setLockBackForMonitor(const QString &screenName, const QString &url, PersonalizationExport::WallpaperSetType type)
{
    Q_UNUSED(type)
    qCDebug(DdcPersonnalizationX11Worker) << "setGreeterBackground " << screenName << url;
    if (screenName.isEmpty() || url.isEmpty())
        return;

    m_personalizationDBusProxy->SetGreeterBackground(url);
}
