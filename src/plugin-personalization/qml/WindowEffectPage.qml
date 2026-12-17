// SPDX-FileCopyrightText: 2024 - 2026 UnionTech Software Technology Co., Ltd.
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick 2.15
import QtQuick.Window 2.15
import QtQuick.Controls 2.3
import QtQuick.Layouts 1.15

import org.deepin.dcc 1.0
import org.deepin.dtk 1.0 as D

DccObject {
    DccTitleObject {
        name: "interfaceAndEffectTitle"
        parentName: "personalization/windowEffect"
        displayName: qsTr("Interface and Effects")
        visible: dccData.platformName() !== "wayland"
        weight: 10
    }

    DccObject {
        name: "interfaceAndEffect"
        parentName: "personalization/windowEffect"
        weight: 100
        pageType: DccObject.Item
        visible: dccData.platformName() !== "wayland"
        page: DccGroupView {}
        InterfaceEffectListview {}
    }

    DccTitleObject {
        name: "windowSettingsTitle"
        parentName: "personalization/windowEffect"
        displayName: qsTr("Window Settings")
        weight: 200
    }

    DccObject {
        name: "windowSettingsGroup"
        parentName: "personalization/windowEffect"
        weight: 300
        pageType: DccObject.Item
        page: DccGroupView {}

        DccObject {
            accessibleId: "PersonalizationRoundedEffect"
            name: "roundedEffect"
            parentName: "personalization/windowEffect/windowSettingsGroup"
            displayName: qsTr("Window rounded corners")
            visible: dccData.model.windowEffectType < InterfaceEffectListview.WindowEffectType.Normal || dccData.platformName() === "wayland"
            weight: 1
            pageType: DccObject.Item
            page: ColumnLayout {
                anchors.fill: parent
                Label {
                    id: speedText
                    Layout.topMargin: 10
                    text: dccObj.displayName
                    Layout.leftMargin: 14
                }

                Flow {
                    id: listview
                    Layout.fillWidth: true
                    Layout.bottomMargin: 10
                    Layout.leftMargin: 10
                    property var tips: [qsTr("None"), qsTr("Small"), qsTr("Medium", "describe size of window rounded corners"), qsTr("Large")]
                    property var icons: ["corner_none", "corner_small", "corner_middle", "corner_big"]
                    spacing: 8
                    Repeater {
                        model: listview.tips.length
                        ColumnLayout {
                            id: layout
                            property bool checked: dccData.model.windowRadius === 6 * index
                            width: 112
                            height: 104
                            Item {
                                // 圆角选项固定为 无/小/中/大，index 作为实例键
                                Accessible.id: "WindowEffectPage_RadiusOption_" + index
                                Accessible.role: Accessible.RadioButton
                                Accessible.checked: layout.checked
                                Layout.preferredHeight: 78
                                Layout.fillWidth: true

                                Rectangle {
                                    anchors.fill: parent
                                    color: "transparent"
                                    border.width: 2
                                    border.color: layout.checked ? D.DTK.platformTheme.activeColor : "transparent"
                                    radius: 7
                                    Control {
                                        id: iconControl
                                        anchors.fill: parent
                                        anchors.margins: 4

                                        contentItem: D.DciIcon {
                                            palette: D.DTK.makeIconPalette(iconControl.palette)
                                            theme: iconControl.D.ColorSelector.controlTheme
                                            sourceSize: Qt.size(width, height)
                                            name: listview.icons[index]
                                        }
                                    }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        dccData.worker.setWindowRadius(6 * index)
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                text: listview.tips[index]
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                color: layout.checked ? D.DTK.platformTheme.activeColor : this.palette.windowText
                            }
                        }
                    }
                }
            }
        }

        DccObject {
            accessibleId: "PersonalizationEnableTransparentWhenMoveWindow"
            name: "enableTransparentWhenMoveWindow"
            parentName: "personalization/windowEffect/windowSettingsGroup"
            displayName: qsTr("Enable transparent effects when moving windows")
            visible: dccData.platformName() === "wayland"
                    || (dccData.model.windowEffectType < InterfaceEffectListview.WindowEffectType.Normal
                        && dccData.model.supportEffects.indexOf("kwin4_effect_translucency") !== -1)
            weight: 2
            pageType: DccObject.Editor
            page: D.Switch {
                Accessible.id: "WindowEffectPage_Switch"
                checked: dccData.model.isMoveWindow
                onCheckedChanged: {
                    dccData.worker.setMovedWindowOpacity(checked)
                }
            }
        }

        DccObject {
            accessibleId: "PersonalizationWobblyWindows"
            name: "wobblyWindows"
            parentName: "personalization/windowEffect/windowSettingsGroup"
            displayName: qsTr("Wobbly windows")
            description: qsTr("Deform windows while they are moving")
            visible: dccData.platformName() === "wayland"
                    || (dccData.model.windowEffectType < InterfaceEffectListview.WindowEffectType.Normal
                        && dccData.model.supportEffects.indexOf("wobblywindows") !== -1)
            weight: 3
            pageType: DccObject.Editor
            page: D.Switch {
                Accessible.id: "WindowEffectPage_WobblyWindowsSwitch"
                checked: dccData.model.isWobblyWindows
                onCheckedChanged: {
                    dccData.worker.setWobblyWindows(checked)
                }
            }
        }

        DccObject {
            accessibleId: "PersonalizationCloseShatter"
            name: "closeShatter"
            parentName: "personalization/windowEffect/windowSettingsGroup"
            displayName: qsTr("Window close shatter effect")
            description: qsTr("Break closing windows into falling pieces")
            visible: dccData.platformName() === "wayland"
                    || (dccData.model.windowEffectType < InterfaceEffectListview.WindowEffectType.Normal
                        && dccData.model.supportEffects.indexOf("fallapart") !== -1)
            weight: 4
            pageType: DccObject.Editor
            page: D.Switch {
                Accessible.id: "WindowEffectPage_CloseShatterSwitch"
                checked: dccData.model.isCloseShatter
                onCheckedChanged: {
                    dccData.worker.setCloseShatter(checked)
                }
            }
        }

        DccObject {
            accessibleId: "PersonalizationMinimizeEffect"
            id: minimizeEffectObject
            property var supportEffects: dccData.model.supportEffects
            name: "minimizeEffect"
            parentName: "personalization/windowEffect/windowSettingsGroup"
            displayName: qsTr("Window Minimize Effect")
            visible: dccData.model.windowEffectType <= InterfaceEffectListview.WindowEffectType.Best 
                    && dccData.platformName() !== "wayland"
                    && (supportEffects.indexOf("kwin4_effect_scale") !== -1 || supportEffects.indexOf("magiclamp") !== -1)
            weight: 7
            pageType: DccObject.Editor
            page: CustomComboBox {
                accessibleId: "PersonalizationMinimizeEffectBox"
                flat: true
                currentIndex: dccData.model.miniEffect
                textRole: "text"
                visibleRole: "support"

                model: [
                    {text: qsTr("Scale"), support: minimizeEffectObject.supportEffects.indexOf("kwin4_effect_scale") !== -1}, 
                    {text: qsTr("Magic Lamp"), support: minimizeEffectObject.supportEffects.indexOf("magiclamp") !== -1}
                ]
                onCurrentIndexChanged: {
                    dccData.worker.setMiniEffect(currentIndex)
                }
            }
        }
    }

    DccTitleObject {
        name: "quasiTilingTitle"
        parentName: "personalization/windowEffect"
        displayName: qsTr("Tiling-like Avoidance")
        visible: dccData.platformName() === "wayland" || dccData.platformName() === "xcb"
        weight: 340
    }

    DccObject {
        name: "quasiTilingGroup"
        parentName: "personalization/windowEffect"
        weight: 350
        pageType: DccObject.Item
        visible: dccData.platformName() === "wayland" || dccData.platformName() === "xcb"
        page: DccGroupView {}

        DccObject {
            accessibleId: "PersonalizationQuasiTilingAvoidance"
            name: "quasiTiling"
            parentName: "personalization/windowEffect/quasiTilingGroup"
            displayName: qsTr("Tiling-like avoidance")
            description: qsTr("Automatically move overlapping windows aside. This is not window tiling: it does not change tiling or maximize state or save a layout")
            weight: 1
            pageType: DccObject.Menu
            page: DccGroupView {}

            DccObject {
                accessibleId: "PersonalizationQuasiTilingMaster"
                name: "quasiTilingMaster"
                parentName: "personalization/windowEffect/quasiTilingGroup/quasiTiling"
                displayName: qsTr("Tiling-like Avoidance")
                description: qsTr("Automatically move overlapping windows aside. This is not window tiling: it does not change tiling or maximize state or save a layout")
                weight: 1
                pageType: DccObject.Editor
                page: D.Switch {
                    Accessible.id: "WindowEffectPage_TilingLikeAvoidanceSwitch"
                    checked: dccData.model.isWindowAvoidance
                    onCheckedChanged: {
                        dccData.worker.setWindowAvoidance(checked)
                    }
                }
            }

            DccObject {
                accessibleId: "PersonalizationStackedAvoidance"
                name: "stackedAvoidance"
                parentName: "personalization/windowEffect/quasiTilingGroup/quasiTiling"
                displayName: qsTr("Stacked window avoidance")
                description: qsTr("When switching to a covered window, slide the windows that were covering it aside and keep them there; the foreground window stays still")
                weight: 3
                pageType: DccObject.Editor
                page: D.Switch {
                    Accessible.id: "WindowEffectPage_StackedAvoidanceSwitch"
                    checked: dccData.model.isWindowStackedAvoidance
                    onCheckedChanged: {
                        dccData.worker.setWindowStackedAvoidance(checked)
                    }
                }
            }

            DccObject {
                accessibleId: "PersonalizationCollisionPush"
                name: "collisionPush"
                parentName: "personalization/windowEffect/quasiTilingGroup/quasiTiling"
                displayName: qsTr("Collision push")
                description: qsTr("Push other windows aside when moving or resizing a window")
                weight: 2
                pageType: DccObject.Editor
                page: D.Switch {
                    Accessible.id: "WindowEffectPage_CollisionPushSwitch"
                    checked: dccData.model.isWindowCollisionPush
                    onCheckedChanged: {
                        dccData.worker.setWindowCollisionPush(checked)
                    }
                }
            }
        }
    }

    DccTitleObject {
        name: "slideEffectsTitle"
        parentName: "personalization/windowEffect"
        displayName: qsTr("Slide Effects")
        visible: dccData.platformName() === "wayland" || dccData.platformName() === "xcb"
        weight: 460
    }

    DccObject {
        name: "slideEffectsGroup"
        parentName: "personalization/windowEffect"
        weight: 470
        pageType: DccObject.Item
        visible: dccData.platformName() === "wayland" || dccData.platformName() === "xcb"
        page: DccGroupView {}

        DccObject {
            accessibleId: "PersonalizationSlideFront"
            name: "slideFront"
            parentName: "personalization/windowEffect/slideEffectsGroup"
            displayName: qsTr("Slide front")
            description: qsTr("When a covered window is raised, slide that raised window itself out to the nearest free position; the covering windows stay still")
            weight: 1
            pageType: DccObject.Editor
            page: D.Switch {
                Accessible.id: "WindowEffectPage_SlideFrontSwitch"
                checked: dccData.model.isWindowSlideFront
                onCheckedChanged: {
                    dccData.worker.setWindowSlideFront(checked)
                }
            }
        }

        DccObject {
            accessibleId: "PersonalizationSlideBack"
            name: "slideBack"
            parentName: "personalization/windowEffect/slideEffectsGroup"
            displayName: qsTr("Slide back")
            description: qsTr("When a covered window is raised, slide the covering windows aside to the nearest side and leave them there; the raised window stays still")
            weight: 2
            pageType: DccObject.Editor
            page: D.Switch {
                Accessible.id: "WindowEffectPage_SlideBackSwitch"
                checked: dccData.model.isWindowSlideBack
                onCheckedChanged: {
                    dccData.worker.setWindowSlideBack(checked)
                }
            }
        }
    }

    DccObject {
        accessibleId: "PersonalizationComputerSuspendsAfter"
        name: "computerSuspendsAfter"
        parentName: "personalization/windowEffect"
        displayName: qsTr("Opacity")
        weight: 600
        visible: dccData.model.windowEffectType < InterfaceEffectListview.WindowEffectType.Normal || dccData.platformName() === "wayland"
        pageType: DccObject.Item
        backgroundType: DccObject.Normal
        page: ColumnLayout {
            Layout.fillHeight: true
            Label {
                Layout.topMargin: 10
                font: D.DTK.fontManager.t6
                text: dccObj.displayName
                Layout.leftMargin: 14
            }

            D.TipsSlider {
                Layout.alignment: Qt.AlignCenter
                Layout.margins: 10
                Layout.fillWidth: true
                tickDirection: D.TipsSlider.TickDirection.Back
                slider.handleType: Slider.HandleType.ArrowBottom
                slider.from: 25
                slider.to: 100
                slider.value: 25
                slider.live: true
                slider.stepSize: 1
                slider.snapMode: Slider.SnapAlways
                ticks: [
                    D.SliderTipItem {
                        text: qsTr("Low")
                    },
                    D.SliderTipItem {
                        text: ""
                    },
                    D.SliderTipItem {
                        text: qsTr("High")
                    }
                ]
                slider.onValueChanged: {
                    dccData.worker.setOpacity(slider.value)
                }

                Component.onCompleted: {
                    slider.value = dccData.model.opacity * 100
                }
            }
        }
    }

    DccObject {
        name: "titleBarGroup"
        parentName: "personalization/windowEffect"
        weight: 700
        pageType: DccObject.Item
        page: DccGroupView {}

        DccObject {
            accessibleId: "PersonalizationTitleBarHeight"
            name: "titleBarHeight"
            parentName: "personalization/windowEffect/titleBarGroup"
            displayName: qsTr("Title Bar Height")
            description: qsTr("Only suitable for application window title bars drawn by the window manager.")
            weight: 1
            backgroundType: DccObject.Normal
            pageType: DccObject.Editor
            page: D.ComboBox {
                Accessible.id: "WindowEffectPage_ComboBox"
                flat: true
                currentIndex: indexOfValue(dccData.model.titleBarHeight)
                model: [
                    {
                        text: qsTr("Extremely small"),
                        value: 24
                    },
                    {
                        text: qsTr("Small"),
                        value: 32
                    },
                    {
                        text: qsTr("Medium", "describe height of window title bar"),
                        value: 40
                    },
                    {
                        text: qsTr("Large"),
                        value: 50
                    }
                ]

                textRole: "text"
                valueRole: "value"

                onCurrentIndexChanged: {
                    var selectedValue = model[currentIndex][valueRole]
                    dccData.worker.setDiabledCompactToTitleHeight()
                    dccData.worker.setTitleBarHeight(selectedValue)
                }

                function indexOfValue(value) {
                    for (var i = 0; i < model.length; i++) {
                        if (model[i][valueRole] === value) {
                            return i
                        }
                    }
                    return -1
                }
            }
        }

        DccObject {
            accessibleId: "PersonalizationGlobalMenu"
            name: "globalMenu"
            parentName: "personalization/windowEffect/titleBarGroup"
            displayName: qsTr("Show application menu in the title bar")
            description: qsTr("Only suitable for application window title bars drawn by the window manager. Restart the application for changes to take effect.")
            visible: dccData.model.globalMenuSupported
            weight: 2
            backgroundType: DccObject.Normal
            pageType: DccObject.Editor
            page: D.Switch {
                Accessible.id: "WindowEffectPage_GlobalMenuSwitch"
                checked: dccData.model.globalMenu
                onCheckedChanged: {
                    if (checked !== dccData.model.globalMenu) {
                        dccData.worker.setGlobalMenu(checked)
                    }
                }
            }
        }
    }

    DccObject {
        accessibleId: "PersonalizationScrollBar"
        id: scrollBarObject
        name: "scrollBar"
        property bool hasDBusProperty: false
        parentName: "personalization/windowEffect"
        displayName: qsTr("Scroll Bars")
        visible: dccData.model.scrollBarPolicyConfig !== "Hidden"
        weight: 800
        backgroundType: DccObject.Normal
        pageType: DccObject.Editor
        page: D.ComboBox {
            Accessible.id: "WindowEffectPage_ComboBox_2"
            flat: true
            enabled: dccData.model.scrollBarPolicyConfig !== "Disabled"
            model: [qsTr("Show on scrolling"), qsTr("Keep shown")]
            currentIndex: {
                let policy = dccData.model.scrollBarPolicy
                if (policy === Qt.ScrollBarAsNeeded) {
                    return 0
                } else {
                    return 1
                }
            }

            onCurrentIndexChanged: {
                if (currentIndex === 0) {
                    dccData.worker.setScrollBarPolicy(Qt.ScrollBarAsNeeded)
                } else if (currentIndex === 1) {
                    dccData.worker.setScrollBarPolicy(Qt.ScrollBarAlwaysOn)
                }
            }
        }
    }

    DccObject {
        accessibleId: "PersonalizationCompact"
        name: "compact"
        parentName: "personalization/windowEffect"
        displayName: qsTr("Compact Display")
        description: qsTr("If enabled, more content is displayed in the window.")
        visible: false && dccData.model.compactDisplayConfig !== "Hidden"
        weight: 900
        backgroundType: DccObject.Normal
        pageType: DccObject.Editor
        page: D.Switch {
            Accessible.id: "WindowEffectPage_Switch_2"
            enabled: dccData.model.compactDisplayConfig !== "Disabled"
            checked: dccData.model.compactDisplay
            onCheckedChanged: {
                dccData.worker.setCompactDisplay(checked)
            }
        }
    }
}
