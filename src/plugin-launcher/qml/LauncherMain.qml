// SPDX-FileCopyrightText: 2026 UnionTech Software Technology Co., Ltd.
//
// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

import org.deepin.dcc 1.0
import org.deepin.dtk 1.0 as D

DccObject {
    DccTitleObject {
        name: "fullscreenTitle"
        parentName: "launcher"
        displayName: qsTr("Fullscreen mode")
        description: qsTr("Appearance and navigation of the fullscreen launcher")
        weight: 10
    }

    DccObject {
        name: "fullscreenGroup"
        parentName: "launcher"
        weight: 20
        pageType: DccObject.Item
        page: DccGroupView {}

        DccObject {
            accessibleId: "LauncherFullscreenScrollDirection"
            name: "fullscreenScrollDirection"
            parentName: "launcher/fullscreenGroup"
            displayName: qsTr("Scroll direction")
            description: qsTr("Choose whether the fullscreen launcher scrolls horizontally or vertically")
            weight: 10
            pageType: DccObject.Editor
            page: D.ComboBox {
                Accessible.id: "LauncherMain_ScrollDirectionComboBox"
                flat: true
                textRole: "text"
                valueRole: "value"
                model: [
                    { text: qsTr("Horizontal"), value: false },
                    { text: qsTr("Vertical"), value: true }
                ]
                currentIndex: dccData.fullscreenVerticalScroll ? 1 : 0
                onActivated: function(index) {
                    dccData.fullscreenVerticalScroll = model[index].value
                }
            }
        }

        DccObject {
            accessibleId: "LauncherFullscreenSortMode"
            name: "fullscreenSortMode"
            parentName: "launcher/fullscreenGroup"
            displayName: qsTr("App sorting")
            description: dccData.fullscreenVerticalScroll
                         ? qsTr("Custom arrangement keeps folders and page positions; alphabetical sorts apps and folders by first letter (pinyin and Latin letters)")
                         : qsTr("Custom arrangement keeps folders and page positions; by category groups apps by type")
            weight: 20
            pageType: DccObject.Editor
            page: D.ComboBox {
                Accessible.id: "LauncherMain_SortModeComboBox"
                flat: true
                textRole: "text"
                valueRole: "value"
                model: dccData.fullscreenVerticalScroll
                       ? [
                           { text: qsTr("Custom arrangement"), value: 0 },
                           { text: qsTr("Alphabetical"), value: 1 }
                         ]
                       : [
                           { text: qsTr("Custom arrangement"), value: 0 },
                           { text: qsTr("By category"), value: 2 }
                         ]
                currentIndex: dccData.fullscreenSortMode === 0 ? 0 : 1
                onActivated: function(index) {
                    dccData.fullscreenSortMode = index === 0 ? 0
                        : (dccData.fullscreenVerticalScroll ? 1 : 2)
                }
            }
        }
    }

    DccTitleObject {
        name: "windowedTitle"
        parentName: "launcher"
        displayName: qsTr("Window mode")
        description: qsTr("Sorting and grouping of the windowed launcher")
        weight: 30
    }

    DccObject {
        name: "windowedGroup"
        parentName: "launcher"
        weight: 40
        pageType: DccObject.Item
        page: DccGroupView {}

        DccObject {
            accessibleId: "LauncherWindowedSortMode"
            name: "windowedSortMode"
            parentName: "launcher/windowedGroup"
            displayName: qsTr("App sorting")
            description: qsTr("Sorting and grouping of applications in the windowed launcher")
            weight: 10
            pageType: DccObject.Editor
            page: D.ComboBox {
                Accessible.id: "LauncherMain_WindowedSortModeComboBox"
                flat: true
                textRole: "text"
                valueRole: "value"
                model: [
                    { text: qsTr("Free sorting"), value: 2 },
                    { text: qsTr("Sort by category"), value: 1 },
                    { text: qsTr("Sort by name"), value: 0 }
                ]
                currentIndex: {
                    switch (dccData.windowedSortMode) {
                    case 0: return 2
                    case 1: return 1
                    default: return 0
                    }
                }
                onActivated: function(index) {
                    dccData.windowedSortMode = model[index].value
                }
            }
        }
    }
}
