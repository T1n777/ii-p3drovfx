import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.bar.shared
import qs.modules.ii.contextMenu
import qs.modules.ii.editMode
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray

PopupWindow {
    id: root
    required property QsMenuHandle trayItemMenuHandle
    // Prefer the item over its id: ids are not unique for Electron/Chrome tray icons.
    property SystemTrayItem trayItem: null
    property string trayItemId: ""
    readonly property var pinTarget: root.trayItem ?? root.trayItemId
    property real popupBackgroundMargin: 0

    signal menuClosed
    signal menuOpened(qsWindow: var) // Correct type is QsWindow, but QML does not like that

    color: "transparent"
    property real padding: Appearance.sizes.elevationMargin

    // Expressive Material 3 grouped-pill mode used inside Dynamic Island / tablet Active Apps.
    property bool expressive: false
    property int expressiveTransformOrigin: Item.TopRight
    readonly property real expressiveRowHeight: 48
    readonly property real expressiveGroupGap: 8
    readonly property real expressiveRowGap: 3
    readonly property real expressiveMaxHeight: 560
    readonly property bool amoledMode: Config.options?.bar?.amoledBackground ?? false
    readonly property color expressiveCardColor: root.amoledMode
        ? "#000000"
        : (Config.options?.bar?.expressiveColors ?? false)
            ? barThemes.getTheme(Config.options.bar.expressiveColorTheme).barBackground
            : Appearance.colors.colLayer0Base
    // Match Dynamic Island dark popup button rows (e.g. BluetoothDialog) + highlight/click colors.
    readonly property color expressiveRowColor: root.amoledMode
        ? ColorUtils.applyAlpha(Appearance.colors.colSurfaceContainerHighest, Math.min(Appearance.colors.colSurfaceContainerHighest.a, 0.16))
        : Appearance.colors.colSurfaceContainerHighest
    readonly property color expressiveRowHighlightColor: ColorUtils.mix(Appearance.colors.colLayer2Hover, Appearance.colors.colPrimaryContainer, 0.68)
    readonly property color expressiveRowPressedColor: Appearance.colors.colPrimaryContainerActive
    readonly property color expressiveBadgeColor: ColorUtils.transparentize(Appearance.colors.colPrimaryContainer, 1.0)
    readonly property color expressiveBadgeHoverColor: Appearance.colors.colPrimaryContainer
    readonly property color expressiveBadgePressedColor: Appearance.colors.colPrimary
    readonly property color expressiveBadgeHoverIconColor: Appearance.colors.colOnPrimaryContainer
    readonly property color expressiveBadgePressedIconColor: Appearance.colors.colOnPrimary

    readonly property var expressiveHoverShapes: [
        MaterialShape.Shape.Cookie7Sided,
        MaterialShape.Shape.Clover4Leaf,
        MaterialShape.Shape.Cookie9Sided,
        MaterialShape.Shape.Sunny,
        MaterialShape.Shape.Puffy,
        MaterialShape.Shape.Cookie6Sided
    ]
    readonly property var _xdgSymbolMap: ({
        "application-exit": "logout",
        "gtk-quit": "logout",
        "system-log-out": "logout",
        "window-close": "close",
        "gtk-close": "close",
        "help-contents": "menu_book",
        "help-browser": "menu_book",
        "gtk-help": "menu_book",
        "system-help": "menu_book",
        "help-about": "info",
        "dialog-information": "info",
        "gtk-about": "info",
        "gtk-info": "info",
        "help-faq": "help",
        "dialog-question": "help",
        "preferences-desktop-keyboard-shortcuts": "keyboard",
        "preferences-desktop-keyboard": "keyboard",
        "input-keyboard": "keyboard",
        "preferences-system": "settings",
        "preferences-other": "settings",
        "configure": "settings",
        "gtk-preferences": "settings",
        "settings-configure": "settings",
        "emblem-system": "settings",
        "system-run": "settings",
        "starred": "star",
        "emblem-favorite": "star",
        "bookmark-new": "star",
        "user-bookmarks": "star",
        "favorite": "star",
        "audio-input-microphone": "mic",
        "microphone": "mic",
        "audio-input-microphone-muted": "mic_off",
        "audio-speakers": "volume_up",
        "audio-card": "volume_up",
        "multimedia-volume-control": "volume_up",
        "audio-volume-muted": "volume_off",
        "audio-headphones": "headphones",
        "audio-headset": "headphones",
        "media-playback-start": "play_arrow",
        "media-playback-pause": "pause",
        "media-playback-stop": "stop",
        "media-skip-forward": "skip_next",
        "media-skip-backward": "skip_previous",
        "view-refresh": "refresh",
        "sync-synchronizing": "refresh",
        "system-reboot": "restart_alt",
        "system-shutdown": "power_settings_new",
        "edit-copy": "content_copy",
        "edit-paste": "content_paste",
        "edit-cut": "content_cut",
        "edit-delete": "delete",
        "user-trash": "delete",
        "edit-clear": "mop",
        "edit-clear-all": "mop",
        "edit-find": "search",
        "system-search": "search",
        "list-add": "add",
        "list-remove": "remove",
        "folder": "folder_open",
        "folder-open": "folder_open",
        "document-open": "folder_open",
        "document-save": "save",
        "network-wireless": "wifi",
        "network-wired": "lan",
        "bluetooth": "bluetooth",
        "bluetooth-active": "bluetooth",
        "dialog-password": "lock",
        "system-lock-screen": "lock",
        "changes-prevent": "lock",
        "view-fullscreen": "open_in_new",
        "view-restore": "open_in_new",
        "window-restore": "open_in_new",
        "notifications": "notifications",
        "preferences-desktop-notification": "notifications",
        "notifications-disabled": "notifications_off"
    })
    readonly property var _labelSymbolRules: [
        [/\bunpin\b/, "keep_off"],
        [/\bpin\b/, "keep"],
        [/preset|profile|equalizer|effect/, "tune"],
        [/\b(mic|microphone|input)\b/, "mic"],
        [/\b(speaker|speakers|output|playback|volume|audio|sound|headphone|headset)\b/, "volume_up"],
        [/shortcut|keybind|hotkey/, "keyboard"],
        [/manual|documentation|guide/, "menu_book"],
        [/\bhelp\b/, "help"],
        [/\babout\b|\bversion\b/, "info"],
        [/setting|preference|config|option/, "settings"],
        [/\b(open|show|window|dashboard)\b/, "open_in_new"],
        [/\b(hide|minimize)\b/, "visibility_off"],
        [/\bmute\b/, "volume_off"],
        [/\bpause\b/, "pause"],
        [/\b(play|resume|start)\b/, "play_arrow"],
        [/\bstop\b/, "stop"],
        [/\b(refresh|reload|sync|update|check for)\b/, "refresh"],
        [/\bdisconnect\b/, "link_off"],
        [/\bconnect\b/, "link"],
        [/\bcopy\b/, "content_copy"],
        [/\b(clear|delete|remove|trash)\b/, "delete_sweep"],
        [/\b(quit|exit|close)\b/, "logout"]
    ]

    function expressiveSymbolFor(entry, title, fallbackSymbol, destructive) {
        if (!entry)
            return fallbackSymbol ?? "";
        if (entry.buttonType === QsMenuButtonType.RadioButton)
            return entry.checkState === Qt.Checked ? "radio_button_checked" : "radio_button_unchecked";
        if (entry.buttonType === QsMenuButtonType.CheckBox)
            return entry.checkState === Qt.Checked ? "check_box" : "check_box_outline_blank";
        if (destructive)
            return "logout";

        const rawIcon = entry.icon ?? "";
        if (rawIcon.startsWith("image://icon/")) {
            let stem = rawIcon.slice("image://icon/".length);
            const qIdx = stem.indexOf("?");
            if (qIdx >= 0)
                stem = stem.slice(0, qIdx);
            stem = stem.toLowerCase().replace(/(-symbolic|\.symbolic)$/, "");
            if (root._xdgSymbolMap[stem])
                return root._xdgSymbolMap[stem];
            if (stem.startsWith("audio-volume-"))
                return "volume_up";
            if (stem.startsWith("microphone-sensitivity-"))
                return "mic";
            if (stem.startsWith("network-wireless-"))
                return "wifi";
        }

        // Only infer from text when no custom raw pixel artwork was supplied.
        if (rawIcon === "" || rawIcon.startsWith("image://icon/")) {
            const lower = (title ?? "").toLowerCase();
            for (let i = 0; i < root._labelSymbolRules.length; i++) {
                if (root._labelSymbolRules[i][0].test(lower))
                    return root._labelSymbolRules[i][1];
            }
            if (entry.hasChildren)
                return "apps";
        }
        return "";
    }

    BarThemes {
        id: barThemes
    }

    // The ii context menu style (ContextMenus): compact is the card every
    // other menu draws, with 32 px rows; comfortable is this menu as it was.
    // The tablet family keeps its own.
    readonly property bool dense: root.expressive ? false : (ContextMenus.compact && PanelFamily.isIi)
    readonly property bool cascade: root.expressive ? false : (ContextMenus.cascade && PanelFamily.isIi)
    readonly property real cardPadding: root.expressive ? 10 : (root.dense ? ContextMenus.compactPadding : 4)
    readonly property real cardRadius: root.expressive ? Appearance.rounding.large : Appearance.rounding.windowRounding
    readonly property real rowRadius: Math.max(Appearance.rounding.verysmall, root.cardRadius - root.cardPadding)

    // The app's entries are one block the user can move or hide; Pin, the
    // separator and their own commands are arranged around it ("tray").
    readonly property var arranged: ContextMenus.arrange("tray", [
        {
            "id": "pin",
            "shown": root.trayItemId !== undefined && root.trayItemId.length > 0,
            "symbol": TrayService.isPinned(root.pinTarget) ? "keep_off" : "keep",
            "title": TrayService.isPinned(root.pinTarget) ? Translation.tr("Unpin") : Translation.tr("Pin")
        },
        { "id": "appEntries" }
    ].filter(entry => entry.shown !== false))
    function triggerArranged(entry: var): void {
        if (entry.custom) {
            root.close();
            ContextMenus.runCustom(entry, root.trayItemId);
            return;
        }
        if (entry.id === "pin") {
            // Repinning moves the item between the bar and the overflow popup,
            // which destroys whatever this menu is anchored to. Close first,
            // then defer the toggle so the menu PopupWindow finishes tearing
            // down before its anchor host is removed from the bar/overflow.
            const target = root.pinTarget;
            root.close();
            Qt.callLater(() => TrayService.togglePin(target));
        }
    }

    // ContextMenus.scale, ii only like the style.
    readonly property real zoom: PanelFamily.isIi ? ContextMenus.scale : 1
    implicitHeight: ((stackView.currentItem ? stackView.currentItem.implicitHeight : 100) + popupBackground.padding * 2) * root.zoom + root.padding * 2
    implicitWidth: popupBackground.implicitWidth * root.zoom + root.padding * 2

    // Mapping before the dbusmenu layout lands sizes the popup for the Pin row only,
    // and Hyprland keeps that size after the entries grow it, cropping the menu.
    // TrayService keeps every layout loaded, so this opens at once; the wait (capped
    // by a short timeout) only covers an item whose layout has not arrived yet.
    property bool openPending: false

    QsMenuOpener {
        id: rootOpener
        menu: root.trayItemMenuHandle
    }

    function open() {
        if ((rootOpener.children?.values?.length ?? 0) > 0) {
            root.show();
            return;
        }
        root.openPending = true;
        openFallback.restart();
    }

    function show() {
        if (!root.openPending && root.visible)
            return;
        root.openPending = false;
        openFallback.stop();
        root.visible = true;
        motion.playEnter(true);
        root.menuOpened(root);
    }

    // A workspace change closes every menu (ContextMenus.dismissAll); the
    // tray lets go of its focus grab on menuClosed.
    Connections {
        target: ContextMenus
        function onDismissAllRequested() {
            if (root.visible || root.openPending)
                root.close();
        }
    }

    function close() {
        root.openPending = false;
        openFallback.stop();
        root.closeCascadesFrom(0);
        root.visible = false;
        while (stackView.depth > 1)
            stackView.pop();
        root.menuClosed();
    }

    // ── Cascade ──────────────────────────────────────────────────────────────
    // A submenu as a popup of its own beside the row that opened it, nested
    // as deep as the app's menu goes. The windows are published so the tray's
    // focus grab can hold them with the menu (SysTray).
    property var cascadeWindows: []
    function closeCascadesFrom(level: int): void {
        const keep = root.cascadeWindows.slice(0, level);
        const drop = root.cascadeWindows.slice(level);
        root.cascadeWindows = keep;
        for (const w of drop) {
            w.visible = false;
            w.destroy();
        }
    }
    function openCascade(handle: var, row: Item, level: int): void {
        root.closeCascadesFrom(level);
        const parentWindow = level === 0 ? root : root.cascadeWindows[level - 1];
        if (!parentWindow || !row)
            return;
        const pos = row.mapToItem(null, 0, 0);
        const w = cascadeComponent.createObject(root, { "handle": handle, "level": level + 1 });
        w.anchor.window = parentWindow;
        w.anchor.rect = Qt.rect(pos.x, pos.y - root.cardPadding, row.width, row.height);
        w.anchor.edges = Edges.Right | Edges.Top;
        w.anchor.gravity = Edges.Right | Edges.Bottom;
        w.anchor.adjustment = PopupAdjustment.FlipX | PopupAdjustment.SlideY;
        w.visible = true;
        root.cascadeWindows = root.cascadeWindows.concat([w]);
    }
    function openSubmenu(handle: var, row: Item, level: int): void {
        if (root.cascade) {
            root.openCascade(handle, row, level);
            return;
        }
        stackView.push(subMenuComponent.createObject(null, {
            "handle": handle,
            "mode": "stacked"
        }));
    }

    ContextMenuMotion {
        id: motion
        compact: root.dense
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.BackButton | Qt.RightButton
        onPressed: event => {
            if ((event.button === Qt.BackButton || event.button === Qt.RightButton) && stackView.depth > 1)
                stackView.pop();
        }

        // The user's menu size: the card is laid out at its own size and
        // scaled from the corner, held to the bar edge it opens from.
        Item {
            id: scaler
            x: root.padding
            y: BarPlacement.vertical ? (parent.height - scaler.height * root.zoom) / 2
                : BarPlacement.bottom ? parent.height - root.padding - scaler.height * root.zoom
                : root.padding
            width: popupBackground.implicitWidth
            height: popupBackground.implicitHeight
            scale: root.zoom
            transformOrigin: Item.TopLeft

        StyledRectangularShadow {
            target: popupBackground
            opacity: popupBackground.opacity
        }

        Rectangle {
            id: popupBackground
            readonly property real padding: root.cardPadding
            anchors.fill: parent

            color: root.expressive ? root.expressiveCardColor
                : root.dense ? Appearance.m3colors.m3surfaceContainer
                : Appearance.colors.colLayer0
            radius: root.cardRadius
            border.width: (root.expressive || root.dense) ? 0 : 1
            border.color: Appearance.colors.colLayer0Border
            clip: true

            // Compact and expressive grow out of the anchor corner on the shared menu
            // motion; legacy comfortable only fades, as it always has.
            opacity: (root.expressive || root.dense) ? motion.reveal : (shownOnce ? 1 : 0)
            property bool shownOnce: false
            Component.onCompleted: shownOnce = true
            scale: (root.expressive || root.dense) ? motion.scale : 1
            transformOrigin: root.expressive ? root.expressiveTransformOrigin
                : BarPlacement.vertical ? (BarPlacement.bottom ? Item.Right : Item.Left)
                : BarPlacement.bottom ? Item.Bottom : Item.Top
            implicitWidth: root.expressive
                ? stackView.implicitWidth + popupBackground.padding * 2
                : root.dense
                ? Math.max(ContextMenus.compactMinWidth, Math.min(ContextMenus.compactMaxWidth, stackView.implicitWidth + popupBackground.padding * 2))
                : stackView.implicitWidth + popupBackground.padding * 2
            implicitHeight: stackView.implicitHeight + popupBackground.padding * 2

            Behavior on opacity {
                enabled: !root.dense && !root.expressive
                animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
            }
            Behavior on implicitHeight {
                animation: Appearance.animation.elementResize.numberAnimation.createObject(this)
            }
            Behavior on implicitWidth {
                animation: Appearance.animation.elementResize.numberAnimation.createObject(this)
            }

            StackView {
                id: stackView
                anchors {
                    fill: parent
                    margins: popupBackground.padding
                }
                pushEnter: NoAnim {}
                pushExit: NoAnim {}
                popEnter: NoAnim {}
                popExit: NoAnim {}

                implicitWidth: currentItem ? currentItem.implicitWidth : 180
                implicitHeight: currentItem ? currentItem.implicitHeight : 80

                initialItem: SubMenu {
                    handle: root.trayItemMenuHandle
                    mode: "root"
                }
            }
        }
        }
    }

    Connections {
        target: rootOpener.children
        function onValuesChanged() {
            // callLater: let the Repeater/ColumnLayout settle implicitHeight before mapping
            if (root.openPending && rootOpener.children.values.length > 0)
                Qt.callLater(root.show);
        }
    }

    Timer {
        id: openFallback
        interval: 400
        onTriggered: if (root.openPending) root.show()
    }

    component NoAnim: Transition {
        NumberAnimation {
            duration: 0
        }
    }

    // A row of the menu's own (Back, Pin, a custom command): the entries'
    // shape, with a Material symbol where an entry has the app's icon.
    component PlainRow: RippleButton {
        id: plainRow
        property string symbol: ""
        property string label: ""
        buttonRadius: root.rowRadius
        horizontalPadding: root.dense ? 10 : 12
        implicitWidth: contentItem.implicitWidth + horizontalPadding * 2
        implicitHeight: root.dense ? 32 : 36
        Layout.fillWidth: true

        contentItem: RowLayout {
            anchors {
                verticalCenter: parent.verticalCenter
                left: parent.left
                right: parent.right
                leftMargin: plainRow.horizontalPadding
                rightMargin: plainRow.horizontalPadding
            }
            spacing: 8
            MaterialSymbol {
                iconSize: 18
                text: plainRow.symbol
            }
            StyledText {
                Layout.fillWidth: true
                text: plainRow.label
                font.pixelSize: Appearance.font.pixelSize.smallie
                elide: Text.ElideRight
            }
        }
    }

    component Separator: Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: root.dense ? 8 : 0
        Layout.rightMargin: root.dense ? 8 : 0
        implicitHeight: 1
        color: root.dense ? Appearance.colors.colOutlineVariant : Appearance.colors.colSubtext
        opacity: root.dense ? 0.6 : 1
        Layout.topMargin: 4
        Layout.bottomMargin: 4
    }

    // One level of the app's menu. "root" carries the arranged rows around
    // the app's entries, "stacked" a Back row over them (inline submenus),
    // "cascade" the entries alone (a side popup).
    component SubMenu: ColumnLayout {
        id: submenu
        required property QsMenuHandle handle
        property string mode: "root"
        property int level: 0
        property bool shown: false
        opacity: shown ? 1 : 0

        Behavior on opacity {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }

        Component.onCompleted: shown = true
        StackView.onActivating: shown = true
        StackView.onDeactivating: shown = false
        StackView.onRemoved: destroy()

        QsMenuOpener {
            id: menuOpener
            menu: submenu.handle
        }

        property int openerRev: 0
        Connections {
            target: menuOpener.children
            function onValuesChanged() {
                submenu.openerRev++;
            }
        }

        FontMetrics {
            id: expressiveMetrics
            font.family: Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.small
            font.weight: Font.Medium
        }

        readonly property var expressiveGroups: {
            void submenu.openerRev;
            void root.arranged;
            if (!root.expressive)
                return [];

            const groups = [];
            let current = [];
            let flatIndex = 0;

            function flushGroup() {
                if (current.length > 0) {
                    groups.push(current);
                    current = [];
                }
            }

            if (submenu.mode === "stacked") {
                groups.push([{
                    kind: "back",
                    symbol: "chevron_left",
                    iconSource: "",
                    title: Translation.tr("Back"),
                    destructive: false,
                    flatIndex: flatIndex++
                }]);
            }

            const slots = submenu.mode === "root" ? root.arranged.rows : [{ "id": "appEntries" }];
            const childrenVals = menuOpener?.children?.values ?? [];

            for (let s = 0; s < slots.length; s++) {
                const slot = slots[s];
                if (slot.separator === true) {
                    flushGroup();
                    continue;
                }
                if (slot.id !== "appEntries") {
                    current.push({
                        kind: "arranged",
                        entry: slot,
                        symbol: slot.symbol ?? "",
                        iconSource: "",
                        title: slot.title ?? "",
                        destructive: false,
                        flatIndex: flatIndex++
                    });
                    // Keep pin/system actions separated cleanly from app entries even if no explicit separator precedes appEntries.
                    if (s + 1 < slots.length && slots[s + 1].id === "appEntries")
                        flushGroup();
                    continue;
                }
                for (let i = 0; i < childrenVals.length; i++) {
                    const entry = childrenVals[i];
                    if (!entry)
                        continue;
                    if (entry.isSeparator) {
                        flushGroup();
                        continue;
                    }
                    const titleText = entry.text ?? "";
                    const lowerTitle = titleText.toLowerCase();
                    const destructive = !entry.hasChildren
                        && entry.buttonType === QsMenuButtonType.None
                        && /^(quit|exit|close app|stop|terminate)/.test(lowerTitle);
                    current.push({
                        kind: "menuEntry",
                        menuEntry: entry,
                        iconSource: entry.icon && entry.icon.length > 0 ? entry.icon : "",
                        symbol: "",
                        title: titleText,
                        destructive: destructive,
                        flatIndex: flatIndex++
                    });
                }
            }
            flushGroup();
            return groups;
        }

        readonly property real expressiveContentWidth: {
            if (!root.expressive)
                return 0;
            let widest = 0;
            for (let g = 0; g < submenu.expressiveGroups.length; g++) {
                const grp = submenu.expressiveGroups[g];
                for (let r = 0; r < grp.length; r++) {
                    const row = grp[r];
                    const title = row.menuEntry ? (row.menuEntry.text ?? "") : (row.title ?? "");
                    widest = Math.max(widest, expressiveMetrics.advanceWidth(title));
                }
            }
            // Account for EditPanelRow left/right padding, 38px badge, spacing, and trailing check/chevron.
            return Math.max(256, Math.min(340, Math.ceil(widest) + 128));
        }

        spacing: 0

        // Cascade: resting on an entry with children opens it beside the
        // menu; resting on any other entry folds deeper levels away.
        Timer {
            id: hoverIntent
            interval: 220
            property var entry: null
            property Item row: null
            onTriggered: {
                if (!root.cascade || !hoverIntent.row)
                    return;
                if (hoverIntent.entry && hoverIntent.entry.hasChildren)
                    root.openCascade(hoverIntent.entry, hoverIntent.row, submenu.level);
                else
                    root.closeCascadesFrom(submenu.level);
            }
        }

        StyledFlickable {
            id: expressiveFlick
            visible: root.expressive
            Layout.fillWidth: true
            Layout.preferredWidth: submenu.expressiveContentWidth
            Layout.preferredHeight: Math.min(root.expressiveMaxHeight, expressiveGroupsCol.implicitHeight)
            implicitWidth: submenu.expressiveContentWidth
            implicitHeight: Math.min(root.expressiveMaxHeight, expressiveGroupsCol.implicitHeight)
            contentWidth: width
            contentHeight: expressiveGroupsCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: expressiveGroupsCol
                width: expressiveFlick.width
                spacing: root.expressiveGroupGap

                Repeater {
                    model: root.expressive ? submenu.expressiveGroups : []

                    delegate: Column {
                        id: groupCol
                        required property var modelData
                        width: expressiveGroupsCol.width
                        spacing: root.expressiveRowGap

                        Repeater {
                            model: groupCol.modelData

                            delegate: EditPanelRow {
                                id: editRow
                                required property var modelData
                                required property int index

                                readonly property QsMenuEntry liveEntry: modelData.menuEntry ?? null
                                readonly property bool isChecked: liveEntry ? (liveEntry.checkState === Qt.Checked) : false
                                readonly property bool hasSubmenu: liveEntry ? liveEntry.hasChildren : false
                                readonly property string resolvedTitle: liveEntry ? (liveEntry.text ?? "") : (modelData.title ?? "")
                                readonly property string resolvedSymbol: root.expressiveSymbolFor(
                                    liveEntry,
                                    resolvedTitle,
                                    modelData.symbol ?? "",
                                    modelData.destructive === true)
                                readonly property string resolvedIconSource: resolvedSymbol !== ""
                                    ? ""
                                    : (liveEntry
                                        ? (liveEntry.icon && liveEntry.icon.length > 0 ? liveEntry.icon : "")
                                        : (modelData.iconSource ?? ""))

                                width: groupCol.width
                                height: root.expressiveRowHeight
                                implicitHeight: root.expressiveRowHeight
                                dense: false
                                expressiveIcon: true
                                expressiveShapeHover: root.expressiveHoverShapes[Math.max(0, modelData.flatIndex ?? index) % root.expressiveHoverShapes.length]
                                hostRadius: root.cardRadius
                                hostPadding: root.cardPadding
                                idleColor: root.expressiveRowColor
                                highlightColor: root.expressiveRowHighlightColor
                                pressedColor: root.expressiveRowPressedColor
                                badgeColor: root.expressiveBadgeColor
                                badgeHoverColor: root.expressiveBadgeHoverColor
                                badgePressedColor: root.expressiveBadgePressedColor
                                badgeHoverIconColor: root.expressiveBadgeHoverIconColor
                                badgePressedIconColor: root.expressiveBadgePressedIconColor
                                first: index === 0
                                last: index === groupCol.modelData.length - 1
                                symbol: resolvedSymbol
                                iconSource: resolvedIconSource
                                title: resolvedTitle
                                selected: isChecked
                                destructive: modelData.destructive === true
                                rowEnabled: liveEntry ? liveEntry.enabled : true
                                trailingKind: hasSubmenu ? "chevron" : (isChecked ? "check" : "none")
                                staggerIndex: Math.min(modelData.flatIndex ?? -1, 8)

                                onActivated: {
                                    if (modelData.kind === "back") {
                                        stackView.pop();
                                        return;
                                    }
                                    if (modelData.kind === "arranged") {
                                        root.triggerArranged(modelData.entry);
                                        return;
                                    }
                                    if (liveEntry) {
                                        if (liveEntry.hasChildren) {
                                            root.openSubmenu(liveEntry, editRow, submenu.level);
                                            return;
                                        }
                                        liveEntry.triggered();
                                        root.close();
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        PlainRow {
            visible: !root.expressive && submenu.mode === "stacked"
            symbol: "chevron_left"
            label: Translation.tr("Back")
            downAction: () => stackView.pop()
        }

        ContextMenuIconBar {
            Layout.fillWidth: true
            Layout.bottomMargin: 4
            visible: !root.expressive && submenu.mode === "root" && root.arranged.bar.length > 0
            entries: submenu.mode === "root" ? root.arranged.bar : []
            hostPadding: root.cardPadding
            onActivated: (entry, button) => root.triggerArranged(entry)
        }

        Repeater {
            // Root: the arranged rows, the app's block among them. Other
            // levels: only the block.
            model: root.expressive ? [] : (submenu.mode === "root" ? root.arranged.rows : [{ "id": "appEntries" }])
            delegate: ColumnLayout {
                id: slot
                required property var modelData
                Layout.fillWidth: true
                spacing: 0

                Separator {
                    visible: slot.modelData.separator === true
                }
                PlainRow {
                    visible: !slot.modelData.separator && slot.modelData.id !== "appEntries"
                    symbol: slot.modelData.symbol ?? ""
                    label: slot.modelData.title ?? ""
                    releaseAction: () => root.triggerArranged(slot.modelData)
                }

                Repeater {
                    id: menuEntriesRepeater
                    model: slot.modelData.id === "appEntries" ? menuOpener.children : null
                    property bool iconColumnNeeded: {
                        if (!menuOpener || !menuOpener.children || !menuOpener.children.values) return false;
                        let vals = menuOpener.children.values;
                        for (let i = 0; i < vals.length; i++) {
                            let entry = vals[i];
                            if (entry && entry.icon && entry.icon.length > 0)
                                return true;
                        }
                        return false;
                    }
                    property bool specialInteractionColumnNeeded: {
                        if (!menuOpener || !menuOpener.children || !menuOpener.children.values) return false;
                        let vals = menuOpener.children.values;
                        for (let i = 0; i < vals.length; i++) {
                            let entry = vals[i];
                            if (entry && entry.buttonType !== undefined && entry.buttonType !== QsMenuButtonType.None)
                                return true;
                        }
                        return false;
                    }
                    delegate: SysTrayMenuEntry {
                        id: entryRow
                        required property QsMenuEntry modelData
                        forceIconColumn: menuEntriesRepeater.iconColumnNeeded
                        forceSpecialInteractionColumn: menuEntriesRepeater.specialInteractionColumnNeeded
                        menuEntry: modelData
                        dense: root.dense
                        buttonRadius: root.rowRadius

                        onDismiss: root.close()
                        onOpenSubmenu: handle => root.openSubmenu(handle, entryRow, submenu.level)
                        onHoveredChanged: {
                            if (!root.cascade || !entryRow.hovered)
                                return;
                            hoverIntent.entry = entryRow.menuEntry;
                            hoverIntent.row = entryRow;
                            hoverIntent.restart();
                        }
                    }
                }
            }
        }
    }

    Component {
        id: subMenuComponent
        SubMenu {}
    }

    // A cascaded level: the card of the menu, beside the row it came from.
    Component {
        id: cascadeComponent
        PopupWindow {
            id: cascadeWindow
            property var handle: null
            property int level: 1
            color: "transparent"
            visible: false
            implicitWidth: cascadeCard.implicitWidth * root.zoom + root.padding * 2
            implicitHeight: cascadeCard.implicitHeight * root.zoom + root.padding * 2

            ContextMenuMotion {
                id: cascadeMotion
                compact: root.dense
                Component.onCompleted: cascadeMotion.playEnter(true)
            }

            StyledRectangularShadow {
                target: cascadeCard
                opacity: cascadeCard.opacity
            }
            Rectangle {
                id: cascadeCard
                x: root.padding
                y: root.padding
                width: implicitWidth
                height: implicitHeight
                color: root.dense ? Appearance.m3colors.m3surfaceContainer : Appearance.colors.colLayer0
                radius: Appearance.rounding.windowRounding
                border.width: root.dense ? 0 : 1
                border.color: Appearance.colors.colLayer0Border
                opacity: cascadeMotion.reveal
                scale: root.zoom * (0.95 + 0.05 * cascadeMotion.grow)
                transformOrigin: Item.TopLeft
                implicitWidth: root.dense
                    ? Math.max(ContextMenus.compactMinWidth, Math.min(ContextMenus.compactMaxWidth, cascadeLevel.implicitWidth + root.cardPadding * 2))
                    : cascadeLevel.implicitWidth + root.cardPadding * 2
                implicitHeight: cascadeLevel.implicitHeight + root.cardPadding * 2

                SubMenu {
                    id: cascadeLevel
                    x: root.cardPadding
                    y: root.cardPadding
                    width: parent.width - root.cardPadding * 2
                    handle: cascadeWindow.handle
                    mode: "cascade"
                    level: cascadeWindow.level
                }
            }
        }
    }
}
