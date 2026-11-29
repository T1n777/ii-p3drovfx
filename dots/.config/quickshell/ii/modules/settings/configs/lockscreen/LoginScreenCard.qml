import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * Integrates the 1:1 Quickshell login screen (quickshell-greetd) into
 * Super+I Lock Screen settings: live status, auto-mirror switch, instant
 * user-space state/wallpaper/Matugen sync, and elevated greeter install/update.
 */
Rectangle {
    id: root

    readonly property bool autoSync: Config.options.lock?.loginScreen?.autoSync ?? true
    property string activeDm: "unknown"
    property bool themeReady: false
    property bool stateWritable: false
    property string lastSync: ""
    property bool busy: false
    property string feedbackText: ""

    readonly property bool greeterActive: root.activeDm === "greetd" && root.themeReady
    readonly property string syncScriptPath: FileUtils.trimFileProtocol(Quickshell.shellPath("scripts/greeter/sync-greeter.sh"))
    readonly property string installScriptPath: FileUtils.trimFileProtocol(Quickshell.shellPath("scripts/greeter/install-greeter.sh"))
    readonly property string statusSummary: {
        if (root.busy)
            return Translation.tr("Applying changes");
        if (root.feedbackText !== "")
            return root.feedbackText;
        if (root.greeterActive)
            return root.lastSync !== ""
                ? `${Translation.tr("Active")} · ${root.lastSync}`
                : Translation.tr("Active · Mirrors lock screen");
        if (root.themeReady)
            return `${Translation.tr("Prepared")} · ${root.activeDm}`;
        return Translation.tr("Not enabled yet");
    }

    readonly property int padding: 20
    radius: Appearance.rounding.verylarge
    color: Appearance.colors.colLayer1
    implicitHeight: mainColumn.implicitHeight + root.padding * 2

    function refreshStatus() {
        statusProc.running = false;
        statusProc.running = true;
    }

    function syncNow() {
        if (!root.stateWritable || root.busy)
            return;
        root.busy = true;
        root.feedbackText = "";
        syncProc.running = false;
        syncProc.running = true;
    }

    function installOrRefreshGreeter() {
        if (root.busy)
            return;
        root.busy = true;
        root.feedbackText = "";
        const user = SystemInfo.username || Quickshell.env("USER") || "pineapple";
        installProc.command = ["pkexec", "bash", root.installScriptPath, user];
        installProc.running = false;
        installProc.running = true;
    }

    Component.onCompleted: root.refreshStatus()

    Process {
        id: statusProc
        command: ["bash", root.syncScriptPath, "--status"]
        stdout: SplitParser {
            onRead: data => {
                const line = data.trim();
                if (!line.startsWith("{"))
                    return;
                try {
                    const obj = JSON.parse(line);
                    root.activeDm = obj.activeDm ?? "unknown";
                    root.themeReady = obj.themeReady === 1 || obj.themeReady === true;
                    root.stateWritable = obj.stateWritable === 1 || obj.stateWritable === true;
                    root.lastSync = obj.lastSync ?? "";
                } catch (e) {}
            }
        }
    }

    Process {
        id: syncProc
        command: ["bash", root.syncScriptPath]
        onExited: (exitCode, exitStatus) => {
            root.busy = false;
            root.feedbackText = exitCode === 0
                ? Translation.tr("Synced")
                : Translation.tr("Sync failed");
            root.refreshStatus();
        }
    }

    Process {
        id: installProc
        onExited: (exitCode, exitStatus) => {
            root.busy = false;
            root.feedbackText = exitCode === 0
                ? Translation.tr("Login screen updated")
                : Translation.tr("Authorization cancelled");
            root.refreshStatus();
        }
    }

    ColumnLayout {
        id: mainColumn
        anchors {
            fill: parent
            margins: root.padding
        }
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            MaterialShapeWrappedMaterialSymbol {
                text: "login"
                iconSize: 22
                padding: 11
                fill: root.greeterActive ? 1 : 0
                shape: root.greeterActive ? MaterialShape.Shape.Cookie7Sided : MaterialShape.Shape.Circle
                color: root.greeterActive ? Appearance.colors.colPrimary : Appearance.colors.colSecondaryContainer
                colSymbol: root.greeterActive ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSecondaryContainer
                Behavior on color {
                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                StyledText {
                    Layout.fillWidth: true
                    text: Translation.tr("Login screen")
                    font.family: Appearance.font.family.title
                    font.variableAxes: Appearance.font.variableAxes.titleRounded
                    font.pixelSize: Appearance.font.pixelSize.larger
                    color: Appearance.colors.colOnLayer1
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.statusSummary
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colSubtext
                    elide: Text.ElideRight
                }
            }
        }

        ConfigSwitch {
            Layout.fillWidth: true
            buttonIcon: "sync"
            text: Translation.tr("Mirror lock screen to login")
            checked: root.autoSync
            onCheckedChanged: {
                Config.options.lock.loginScreen.autoSync = checked;
                if (checked && root.stateWritable)
                    root.syncNow();
            }
            StyledToolTip {
                text: Translation.tr("Keep wallpaper, Matugen palette, blur, translucency, widgets, and password styling in sync with the greetd login screen.")
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            RippleButton {
                visible: root.stateWritable
                enabled: !root.busy
                implicitHeight: 38
                implicitWidth: syncBtnRow.implicitWidth + 28
                buttonRadius: height / 2
                buttonRadiusPressed: Appearance.rounding.normal
                colBackground: Appearance.colors.colSecondaryContainer
                colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                colRipple: Appearance.colors.colSecondaryContainerActive
                onClicked: root.syncNow()

                contentItem: Item {
                    RowLayout {
                        id: syncBtnRow
                        anchors.centerIn: parent
                        spacing: 6
                        MaterialSymbol {
                            text: "sync"
                            iconSize: 18
                            fill: 1
                            color: Appearance.colors.colOnSecondaryContainer
                        }
                        StyledText {
                            text: Translation.tr("Sync now")
                            font.pixelSize: Appearance.font.pixelSize.small
                            font.weight: Font.DemiBold
                            color: Appearance.colors.colOnSecondaryContainer
                        }
                    }
                }
            }

            RippleButton {
                enabled: !root.busy
                implicitHeight: 38
                implicitWidth: setupBtnRow.implicitWidth + 28
                buttonRadius: height / 2
                buttonRadiusPressed: Appearance.rounding.normal
                colBackground: root.greeterActive ? Appearance.colors.colSurfaceContainerHighest : Appearance.colors.colPrimary
                colBackgroundHover: root.greeterActive ? Appearance.colors.colSurfaceContainerHighestHover : Appearance.colors.colPrimaryHover
                colRipple: root.greeterActive ? Appearance.colors.colSurfaceContainerHighestActive : Appearance.colors.colPrimaryActive
                onClicked: root.installOrRefreshGreeter()

                contentItem: Item {
                    RowLayout {
                        id: setupBtnRow
                        anchors.centerIn: parent
                        spacing: 6
                        MaterialSymbol {
                            text: root.greeterActive ? "system_update_alt" : "auto_awesome"
                            iconSize: 18
                            fill: 1
                            color: root.greeterActive ? Appearance.colors.colOnSurface : Appearance.colors.colOnPrimary
                        }
                        StyledText {
                            text: root.greeterActive
                                ? Translation.tr("Refresh shell files")
                                : Translation.tr("Enable Quickshell login")
                            font.pixelSize: Appearance.font.pixelSize.small
                            font.weight: Font.DemiBold
                            color: root.greeterActive ? Appearance.colors.colOnSurface : Appearance.colors.colOnPrimary
                        }
                    }
                }
            }
        }
    }
}
