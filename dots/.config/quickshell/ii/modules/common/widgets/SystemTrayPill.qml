import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.functions

/**
 * The system tray pill: a wide button saying how many background apps are alive,
 * which opens whatever surface the host keeps the tray in.
 *
 * Extracted verbatim from the tablet shade's action row so the shade and the
 * island's dashboard tile are the same component — same pill, same metrics, one
 * place to change. Everything is a function of `rowHeight`, so it stays thumb-sized
 * in the shade and tile-sized in the grid; hosts that only have a row of pixels
 * (56 in the island's grid) set `rowHeight` to the surface height and the pill
 * follows.
 *
 * The pill does not own the tray surface: a click emits `trayRequested` and the
 * host opens its own dialog/page. `interactionEnabled` lets a host freeze clicks
 * without dimming the pill — the dashboard tile switches it off while editing, so a
 * press starts a drag instead of opening the dialog.
 */
RippleButton {
    id: pill

    /** The height this pill is laid out for; every inner metric derives from it. */
    property real rowHeight: 64
    /** False while the host wants presses for something else (edit-mode drag). */
    property bool interactionEnabled: true

    signal trayRequested()

    readonly property var trayItems: TrayService.allItems ?? []
    readonly property int trayItemCount: pill.trayItems.length
    // Keep narrow 2x1 / 3x1 tiles readable while letting wide 6x1 pills preview more apps.
    readonly property int maxVisibleIcons: pill.width >= 360 ? 5 : (pill.width >= 250 ? 3 : 2)
    readonly property bool hasOverflow: pill.trayItemCount > pill.maxVisibleIcons
    readonly property int shownIconCount: pill.hasOverflow ? Math.max(1, pill.maxVisibleIcons - 1) : pill.trayItemCount
    readonly property var visibleTrayItems: pill.trayItems.slice(0, pill.shownIconCount)
    readonly property int overflowCount: Math.max(0, pill.trayItemCount - pill.shownIconCount)
    readonly property real iconBadgeSize: Math.max(22, Math.min(Math.round(pill.rowHeight * 0.60), pill.height > 0 ? pill.height - 10 : 34))
    readonly property real iconOverlap: Math.round(pill.iconBadgeSize * 0.28)
    // Match the pill's solid tone so stacked circular cutouts never bleed through.
    readonly property color badgeCutoutColor: pill.down
        ? ColorUtils.mix(pill.colBackground, Appearance.colors.colPrimaryContainer, 0.55)
        : (pill.hovered ? ColorUtils.mix(pill.colBackground, Appearance.colors.colPrimaryContainer, 0.75) : pill.colBackground)

    buttonRadius: Appearance.rounding.full
    buttonRadiusPressed: Appearance.rounding.large
    colBackground: Appearance.colors.colLayer2
    colBackgroundHover: ColorUtils.mix(Appearance.colors.colLayer2Hover, Appearance.colors.colPrimaryContainer, 0.72)
    colBackgroundActive: Appearance.colors.colPrimaryContainerActive
    colRipple: Appearance.colors.colPrimaryContainerActive

    enabled: pill.interactionEnabled && pill.trayItemCount > 0
    opacity: pill.trayItemCount > 0 ? 1.0 : 0.6
    onClicked: pill.trayRequested()

    contentItem: RowLayout {
        anchors {
            fill: parent
            leftMargin: Math.round(pill.rowHeight * 0.24)
            rightMargin: Math.round(pill.rowHeight * 0.22)
        }
        spacing: Math.round(pill.rowHeight * 0.20)

        MaterialSymbol {
            Layout.alignment: Qt.AlignVCenter
            text: "info"
            iconSize: Math.round(pill.rowHeight * 0.38)
            color: Appearance.colors.colOnLayer1
        }

        StyledText {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            elide: Text.ElideRight
            color: Appearance.colors.colOnLayer1
            font.pixelSize: Math.round(Appearance.font.pixelSize.normal * 1.15)
            font.weight: 500
            text: {
                if (pill.trayItemCount === 0)
                    return Translation.tr("No background apps");
                if (pill.trayItemCount === 1)
                    return Translation.tr("1 app is active");
                return Translation.tr("%1 apps are active").arg(pill.trayItemCount);
            }
        }

        Row {
            id: trayStack
            Layout.alignment: Qt.AlignVCenter
            visible: pill.trayItemCount > 0
            spacing: pill.hovered ? -Math.round(pill.iconOverlap * 0.68) : -pill.iconOverlap

            Behavior on spacing {
                enabled: !Appearance.reducedMotion
                animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(trayStack)
            }

            Repeater {
                model: ScriptModel {
                    values: pill.visibleTrayItems
                }

                delegate: Rectangle {
                    id: iconBadge
                    required property SystemTrayItem modelData
                    required property int index

                    width: pill.iconBadgeSize
                    height: pill.iconBadgeSize
                    radius: width / 2
                    z: index + 1
                    color: pill.down
                        ? Appearance.colors.colPrimary
                        : (pill.hovered ? Appearance.colors.colPrimaryContainer : ColorUtils.mix(Appearance.colors.colLayer3, Appearance.colors.colOnSurface, 0.88))
                    border.width: 2
                    border.color: pill.badgeCutoutColor
                    antialiasing: true

                    Behavior on color {
                        enabled: !Appearance.reducedMotion
                        animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(iconBadge)
                    }

                    readonly property string iconSource: iconBadge.modelData?.icon ?? ""
                    readonly property real innerSize: Math.round((pill.iconBadgeSize - 6) * 0.64)

                    // Inner crisp ring so overlapping circles have defined borders on AMOLED & dark surfaces.
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 2
                        radius: width / 2
                        color: "transparent"
                        border.width: 1
                        border.color: pill.down
                            ? Appearance.colors.colPrimary
                            : (pill.hovered ? Appearance.colors.colPrimary : ColorUtils.transparentize(Appearance.colors.colOutline, 0.30))
                        antialiasing: true
                    }

                    IconImage {
                        anchors.centerIn: parent
                        visible: iconBadge.iconSource.length > 0
                        width: iconBadge.innerSize
                        height: iconBadge.innerSize
                        implicitSize: iconBadge.innerSize
                        mipmap: true
                        source: iconBadge.iconSource
                    }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        visible: iconBadge.iconSource.length === 0
                        text: "apps"
                        iconSize: Math.round(iconBadge.innerSize * 0.9)
                        color: pill.down ? Appearance.colors.colOnPrimary : (pill.hovered ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnLayer2)
                    }
                }
            }

            Rectangle {
                visible: pill.overflowCount > 0
                width: pill.iconBadgeSize
                height: pill.iconBadgeSize
                radius: width / 2
                z: pill.shownIconCount + 2
                color: Appearance.colors.colPrimaryContainer
                border.width: 2
                border.color: pill.badgeCutoutColor
                antialiasing: true

                StyledText {
                    anchors.centerIn: parent
                    text: `+${pill.overflowCount}`
                    font.pixelSize: Math.max(10, Math.round(pill.iconBadgeSize * 0.34))
                    font.family: Appearance.font.family.numbers
                    font.weight: Font.Bold
                    color: Appearance.colors.colOnPrimaryContainer
                }
            }
        }
    }
}
