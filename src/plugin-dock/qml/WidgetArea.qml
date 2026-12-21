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
        description: qsTr("Choose which widgets appear on the Dock and drag to reorder them")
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

        page: Rectangle {
            id: listRoot

            readonly property int rowHeight: 48
            property bool dragging: false
            property string dragKey: ""
            property bool appletAtTop: false
            property D.Palette panelColor: D.Palette {
                normal: Qt.rgba(1, 1, 1, 1)
                normalDark: Qt.rgba(1, 1, 1, 0.05)
            }

            visible: widgetListModel.count > 0
            implicitHeight: widgetListModel.count > 0 ? widgetListModel.count * rowHeight : 0
            radius: 8
            color: listRoot.D.ColorSelector.panelColor
            clip: true

            function isAppletKey(key) {
                return key.indexOf("applet:") === 0
            }

            function backendOrderKeys() {
                const keys = []
                const items = dccData.widgetItems || []
                for (let i = 0; i < items.length; ++i)
                    keys.push(items[i].key)
                return keys
            }

            function localOrderKeys() {
                const keys = []
                for (let i = 0; i < widgetListModel.count; ++i)
                    keys.push(widgetListModel.get(i).itemKey)
                return keys
            }

            function sameOrder(a, b) {
                if (a.length !== b.length)
                    return false
                for (let i = 0; i < a.length; ++i) {
                    if (a[i] !== b[i])
                        return false
                }
                return true
            }

            function syncFromBackend() {
                if (dragging)
                    return
                const items = dccData.widgetItems || []
                if (sameOrder(backendOrderKeys(), localOrderKeys())) {
                    for (let i = 0; i < items.length; ++i) {
                        widgetListModel.setProperty(i, "displayName", items[i].displayName)
                        widgetListModel.setProperty(i, "icon", items[i].icon || "")
                        widgetListModel.setProperty(i, "visible", items[i].visible)
                    }
                    return
                }
                widgetListModel.clear()
                for (let j = 0; j < items.length; ++j) {
                    widgetListModel.append({
                        itemKey: items[j].key,
                        displayName: items[j].displayName,
                        icon: items[j].icon || "",
                        visible: items[j].visible
                    })
                }
            }

            function beginDrag(key) {
                dragging = true
                dragKey = key
                appletAtTop = widgetListModel.count > 0
                    && isAppletKey(widgetListModel.get(0).itemKey)
            }

            function updateDrag(pointerY) {
                if (!dragging || dragKey === "")
                    return
                let current = -1
                for (let i = 0; i < widgetListModel.count; ++i) {
                    if (widgetListModel.get(i).itemKey === dragKey) {
                        current = i
                        break
                    }
                }
                if (current < 0)
                    return

                const count = widgetListModel.count
                let target = Math.floor(pointerY / rowHeight)
                if (isAppletKey(dragKey)) {
                    // The standalone applet (weather) is a single dock item and
                    // stays at either end of the card widget cluster.
                    target = pointerY < (count * rowHeight) / 2 ? 0 : count - 1
                } else {
                    // Keep the applet on its side while card widgets move among
                    // themselves.
                    const minIndex = appletAtTop ? 1 : 0
                    const maxIndex = appletAtTop ? count - 1 : count - 2
                    target = Math.max(minIndex, Math.min(maxIndex, target))
                }
                target = Math.max(0, Math.min(count - 1, target))
                if (target !== current)
                    widgetListModel.move(current, target, 1)
            }

            function endDrag() {
                if (!dragging)
                    return
                dragging = false
                dragKey = ""
                dccData.setWidgetOrder(localOrderKeys())
            }

            Component.onCompleted: syncFromBackend()

            Connections {
                target: dccData
                function onWidgetItemsChanged() {
                    listRoot.syncFromBackend()
                }
            }

            ListModel {
                id: widgetListModel
            }

            ListView {
                id: widgetList
                anchors.fill: parent
                interactive: false
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: widgetListModel

                displaced: Transition {
                    NumberAnimation {
                        properties: "y"
                        duration: 120
                        easing.type: Easing.OutCubic
                    }
                }

                delegate: Item {
                    id: widgetRow
                    Accessible.id: "DockWidgetRow_" + model.itemKey
                    Accessible.role: Accessible.ListItem
                    Accessible.name: model.displayName

                    property D.Palette textColor: D.Palette {
                        normal: Qt.rgba(0, 0, 0, 0.9)
                        normalDark: Qt.rgba(1, 1, 1, 0.9)
                    }
                    property D.Palette separatorColor: D.Palette {
                        normal: Qt.rgba(0, 0, 0, 0.05)
                        normalDark: Qt.rgba(1, 1, 1, 0.05)
                    }
                    property D.Palette hoverColor: D.Palette {
                        normal: Qt.rgba(0, 0, 0, 0.06)
                        normalDark: Qt.rgba(1, 1, 1, 0.08)
                    }
                    property D.Palette handleColor: D.Palette {
                        normal: Qt.rgba(0, 0, 0, 0.45)
                        normalDark: Qt.rgba(1, 1, 1, 0.45)
                    }
                    readonly property bool isDragged: listRoot.dragging && listRoot.dragKey === model.itemKey

                    width: widgetList.width
                    height: listRoot.rowHeight
                    z: isDragged ? 2 : 0

                    HoverHandler {
                        id: rowHover
                    }

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 2
                        radius: 6
                        color: widgetRow.D.ColorSelector.hoverColor
                        opacity: widgetRow.isDragged ? 1 : (rowHover.hovered ? 0.7 : 0)

                        Behavior on opacity {
                            NumberAnimation { duration: 100 }
                        }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 10
                        spacing: 8

                        D.DciIcon {
                            visible: (model.icon || "").length > 0
                            Layout.preferredWidth: visible ? 16 : 0
                            Layout.preferredHeight: 16
                            Layout.alignment: Qt.AlignVCenter
                            sourceSize: Qt.size(16, 16)
                            name: model.icon || ""
                            palette: D.DTK.makeIconPalette(widgetRow.palette)
                            theme: D.DTK.themeType
                        }

                        Label {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            text: model.displayName
                            elide: Text.ElideRight
                            color: widgetRow.D.ColorSelector.textColor
                            font: D.DTK.fontManager.t6
                        }

                        DccCheckIcon {
                            Layout.alignment: Qt.AlignVCenter
                            accessibleId: "DockWidgetCheck_" + model.itemKey
                            checked: model.visible
                            onClicked: {
                                dccData.dockInter.setWidgetVisible(model.itemKey, !model.visible)
                            }
                        }

                        Item {
                            id: dragHandle
                            Layout.alignment: Qt.AlignVCenter
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 36

                            Grid {
                                anchors.centerIn: parent
                                columns: 2
                                columnSpacing: 3
                                rowSpacing: 3

                                Repeater {
                                    model: 6
                                    Rectangle {
                                        width: 3
                                        height: 3
                                        radius: 1.5
                                        color: widgetRow.D.ColorSelector.handleColor
                                    }
                                }
                            }

                            MouseArea {
                                id: dragArea
                                anchors.fill: parent
                                hoverEnabled: true
                                preventStealing: true
                                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                                onPressed: listRoot.beginDrag(model.itemKey)
                                onPositionChanged: function(mouse) {
                                    if (!pressed)
                                        return
                                    const pos = mapToItem(widgetList, mouse.x, mouse.y)
                                    listRoot.updateDrag(pos.y)
                                }
                                onReleased: listRoot.endDrag()
                                onCanceled: listRoot.endDrag()
                            }
                        }
                    }

                    Rectangle {
                        visible: index < widgetListModel.count - 1
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 14
                        height: 1
                        color: widgetRow.D.ColorSelector.separatorColor
                    }
                }
            }
        }
    }
}
