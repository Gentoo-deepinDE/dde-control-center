//SPDX-FileCopyrightText: 2024 - 2026 UnionTech Software Technology Co., Ltd.
//
//SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick 2.15
import QtQuick.Window 2.15
import QtQuick.Controls 2.3
import QtQuick.Layouts 1.15

import org.deepin.dcc 1.0
import org.deepin.dtk 1.0 as D

DccObject {
    Connections {
        target: DccApp
        function onActiveObjectChanged(activeObject) {
            if (dccData && activeObject && activeObject.name === "widgetArea") {
                dccData.loadWidgetData()
            }
        }
    }

    DccObject {
        accessibleId: "DockWidgetAreaTitle"
        name: "widgetAreaTitle"
        weight: 10
        parentName: "personalization/dock/widgetArea"
        pageType: DccObject.Item
        displayName: qsTr("Widgets")
        description: qsTr("Choose which widgets appear on the Dock")
        onParentItemChanged: item => { if (item) item.activeFocusOnTab = false }
        page: ColumnLayout {
            Label {
                property D.Palette textColor: D.Palette {
                    normal: Qt.rgba(0, 0, 0, 0.9)
                    normalDark: Qt.rgba(1, 1, 1, 0.9)
                }
                font.family: D.DTK.fontManager.t5.family
                font.pixelSize: D.DTK.fontManager.t5.pixelSize
                font.weight: 500
                Layout.leftMargin: 14
                text: dccObj.displayName
                color: D.ColorSelector.textColor
            }
            Label {
                Layout.leftMargin: 14
                text: dccObj.description
            }
        }
    }

    DccObject {
        name: "widgetAreaView"
        parentName: "personalization/dock/widgetArea"
        weight: 100
        pageType: DccObject.Item
        page: DccGroupView {}

        DccRepeater {
            model: dccData.widgetModel
            delegate: DccObject {
                name: "widget" + model.key
                property real iconSize: 16
                parentName: "personalization/dock/widgetArea/widgetAreaView"
                weight: 10 + index * 10
                backgroundType: DccObject.Normal
                icon: model.icon
                displayName: model.displayName
                pageType: DccObject.Editor
                page: DccCheckIcon {
                    accessibleId: "DockWidgetCheck_" + model.key
                    checked: model.visible
                    onClicked: {
                        dccData.dockInter.setWidgetVisible(model.key, !checked)
                    }
                }
            }
        }
    }
}
