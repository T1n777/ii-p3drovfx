import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.settings.configs.lockscreen
import "../../settings/configs/lockscreen/LockLook.js" as LockLook

/**
 * Full 1:1 desktop lockscreen view adapted for greetd login:
 * full-resolution wallpaper + LockEffectLayer shader stack, LockWidgetLayer
 * desktop/lock widgets, LockSurface islands/clock/password chars, plus an
 * optional greeter session/user switcher pill when driven by QsGreet.
 */
Item {
    id: root

    required property QtObject context
    property string sessionLabel: ""
    property int sessionCount: 0
    property string userLabel: ""
    property int userCount: 0
    property string statusMessage: ""
    property bool powerEnabled: true

    signal cycleSessionRequested()
    signal cycleUserRequested()

    readonly property var lockCfg: Config.options?.lock ?? ({})
    readonly property var bgCfg: Config.options?.background ?? ({})
    readonly property string monitorName: {
        const sName = root.Window.screen?.name ?? "";
        const widgets = root.bgCfg?.activeWidgets ?? [];
        for (let i = 0; i < widgets.length; i++) {
            const lp = widgets[i]?.lockPositions;
            const p = widgets[i]?.positions;
            if ((lp && sName && lp[sName]) || (p && sName && p[sName]))
                return sName;
        }
        for (let i = 0; i < widgets.length; i++) {
            const lp = widgets[i]?.lockPositions;
            if (lp) {
                const keys = Object.keys(lp);
                if (keys.length > 0)
                    return keys[0];
            }
        }
        return sName;
    }

    readonly property real blurRadius: LockLook.valueOf(root.lockCfg, "blur")
    readonly property real desaturation: LockLook.valueOf(root.lockCfg, "desaturate")
    readonly property real colorWash: LockLook.valueOf(root.lockCfg, "colorWash")
    readonly property real vignette: LockLook.valueOf(root.lockCfg, "vignette")

    readonly property string rawWallpaperPath: {
        const sep = root.bgCfg?.useSeparateLockscreenWallpaper ?? false;
        const lockWall = root.bgCfg?.lockscreenWallpaperPath ?? "";
        const deskWall = root.bgCfg?.wallpaperPath ?? "";
        const chosen = (sep && lockWall !== "") ? lockWall : deskWall;
        const lower = chosen.toLowerCase();
        const isVideo = lower.endsWith(".mp4") || lower.endsWith(".webm") || lower.endsWith(".mkv") || lower.endsWith(".avi") || lower.endsWith(".mov");
        if (isVideo && (root.bgCfg?.thumbnailPath ?? "") !== "")
            return root.bgCfg.thumbnailPath;
        if (chosen !== "")
            return chosen;
        return `${Directories.assetsPath}/images/default_wallpaper.png`;
    }
    readonly property url wallpaperSource: root.rawWallpaperPath.includes("://")
        ? root.rawWallpaperPath
        : Qt.resolvedUrl("file://" + root.rawWallpaperPath)

    // Sync failed password placeholder & shake animation with LockSurface
    Connections {
        target: root.context
        ignoreUnknownSignals: true
        function onFailed() {
            GlobalStates.screenUnlockFailed = true;
        }
        function onCurrentTextChanged() {
            if ((root.context?.currentText ?? "").length > 0)
                GlobalStates.screenUnlockFailed = false;
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.colors.colLayer0Base
    }

    Image {
        id: wallpaperPicture
        anchors.fill: parent
        asynchronous: true
        smooth: true
        mipmap: true
        fillMode: Image.PreserveAspectCrop
        source: root.wallpaperSource
        visible: false
    }

    ShaderEffectSource {
        id: wallpaperSourceProxy
        anchors.fill: parent
        sourceItem: wallpaperPicture
        hideSource: true
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: wallpaperSourceProxy
        autoPaddingEnabled: false
        blurEnabled: root.blurRadius > 0.1
        blurMax: 48
        blur: Math.min(1, root.blurRadius * 2 / 48)
        saturation: -root.desaturation
    }

    Rectangle {
        anchors.fill: parent
        color: ColorUtils.transparentize(Appearance.colors.colLayer0, 0.7)
        opacity: Math.min(1, root.blurRadius / 5)
    }

    Rectangle {
        anchors.fill: parent
        color: Appearance.colors.colPrimary
        opacity: root.colorWash
    }

    Canvas {
        id: vignetteCanvas
        anchors.fill: parent
        opacity: root.vignette
        visible: opacity > 0.001
        onPaint: {
            const ctx = getContext("2d");
            const w = width;
            const h = height;
            if (w <= 0 || h <= 0)
                return;
            ctx.clearRect(0, 0, w, h);
            const cx = w / 2;
            const cy = h / 2;
            const outer = Math.hypot(cx, cy);
            const grad = ctx.createRadialGradient(cx, cy, outer * 0.35, cx, cy, outer);
            grad.addColorStop(0.0, "rgba(0, 0, 0, 0)");
            grad.addColorStop(0.5, "rgba(0, 0, 0, 0.3)");
            grad.addColorStop(0.8, "rgba(0, 0, 0, 0.7)");
            grad.addColorStop(1.0, "rgba(0, 0, 0, 0.95)");
            ctx.fillStyle = grad;
            ctx.fillRect(0, 0, w, h);
        }
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onAvailableChanged: if (available) requestPaint()
    }

    LockWidgetLayer {
        id: widgetLayer
        anchors.fill: parent
        atLock: true
        monitorName: root.monitorName
    }

    LockSurface {
        id: lockSurface
        anchors.fill: parent
        context: root.context
        interactive: true
        active: true
        sampleNotifications: []
    }

    // Greeter controls: session selector + user switcher (when multiple) styled as an ii Toolbar pill.
    Toolbar {
        id: greeterIsland
        visible: root.sessionLabel !== "" || (root.userCount > 1 && root.userLabel !== "")
        readonly property bool notifsTopLeft: (root.lockCfg?.notifications?.position ?? "top_right") === "top_left"
        anchors {
            left: parent.left
            leftMargin: 20
            top: notifsTopLeft ? undefined : parent.top
            topMargin: 20
            bottom: notifsTopLeft ? parent.bottom : undefined
            bottomMargin: 20
        }
        z: 30
        scale: lockSurface.toolbarScale
        opacity: lockSurface.toolbarOpacity

        ToolbarButton {
            id: userSwitcherButton
            visible: root.userCount > 1 && root.userLabel !== ""
            Layout.fillHeight: true
            Layout.preferredWidth: userRow.implicitWidth + 20
            colBackground: Appearance.colors.colSecondaryContainer
            colBackgroundHover: Appearance.colors.colSecondaryContainerHover
            colRipple: Appearance.colors.colSecondaryContainerActive
            onClicked: {
                root.cycleUserRequested();
                lockSurface.forceFieldFocus();
            }

            contentItem: RowLayout {
                id: userRow
                anchors.centerIn: parent
                spacing: 6

                MaterialSymbol {
                    text: "account_circle"
                    iconSize: 18
                    fill: 1
                    color: Appearance.colors.colOnSecondaryContainer
                }
                StyledText {
                    text: root.userLabel
                    font.pixelSize: Appearance.font.pixelSize.small
                    font.weight: Font.Medium
                    color: Appearance.colors.colOnSecondaryContainer
                }
            }
        }

        ToolbarButton {
            id: sessionSwitcherButton
            visible: root.sessionLabel !== ""
            Layout.fillHeight: true
            Layout.preferredWidth: sessionRow.implicitWidth + 20
            colBackground: Appearance.colors.colPrimaryContainer
            colBackgroundHover: Appearance.colors.colPrimaryContainerHover
            colRipple: Appearance.colors.colPrimaryContainerActive
            onClicked: {
                if (root.sessionCount > 1)
                    root.cycleSessionRequested();
                lockSurface.forceFieldFocus();
            }

            contentItem: RowLayout {
                id: sessionRow
                anchors.centerIn: parent
                spacing: 6

                MaterialSymbol {
                    text: "desktop_windows"
                    iconSize: 18
                    fill: 1
                    color: Appearance.colors.colOnPrimaryContainer
                }
                StyledText {
                    text: root.sessionLabel
                    font.pixelSize: Appearance.font.pixelSize.small
                    font.weight: Font.Medium
                    color: Appearance.colors.colOnPrimaryContainer
                }
            }
        }
    }

    Toolbar {
        visible: root.statusMessage.length > 0
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: 86
        }
        z: 30
        colBackground: Appearance.colors.colPrimaryContainer

        RowLayout {
            Layout.fillHeight: true
            Layout.leftMargin: 14
            Layout.rightMargin: 14
            spacing: 8

            MaterialSymbol {
                text: "info"
                iconSize: 18
                fill: 1
                color: Appearance.colors.colOnPrimaryContainer
            }
            StyledText {
                text: root.statusMessage
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colOnPrimaryContainer
            }
        }
    }

    function forceActiveFocus() {
        lockSurface.forceFieldFocus();
    }
}
