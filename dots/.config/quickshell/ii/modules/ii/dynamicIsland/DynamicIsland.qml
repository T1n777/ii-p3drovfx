pragma ComponentBehavior: Bound

import qs
import qs.modules.common
import qs.modules.ii.dynamicIsland.core
import qs.modules.ii.dynamicIsland.styles.notch
import QtQuick
import Quickshell
import Quickshell.Hyprland

Scope {
    id: root

    readonly property var panelWindow: {
        const instances = islandVariants.instances;
        if (!instances || instances.length === 0)
            return null;
        const focusedName = Hyprland.focusedMonitor?.name ?? "";
        if (focusedName !== "") {
            for (let i = 0; i < instances.length; i++) {
                const inst = instances[i];
                if (inst && inst.modelData?.name === focusedName && inst.panelWindow)
                    return inst.panelWindow;
            }
        }
        for (let i = 0; i < instances.length; i++) {
            const inst = instances[i];
            if (inst && inst.panelWindow)
                return inst.panelWindow;
        }
        return null;
    }

    Variants {
        id: islandVariants

        readonly property var variantModel: {
            if (!IslandPolicy.enabled)
                return [];
            if (IslandPolicy.onlyShowOnSingleMonitor) {
                const target = IslandPolicy.singleMonitorName;
                const found = Quickshell.screens.find(s => s.name === target);
                return found ? [found] : (Quickshell.screens.length > 0 ? [Quickshell.screens[0]] : []);
            }
            return GlobalStates.allowedScreens;
        }

        model: variantModel

        delegate: Scope {
            id: monitorIslandScope
            required property ShellScreen modelData
            readonly property var panelWindow: islandLoader.item ? islandLoader.item.panelWindow : null

            LazyLoader {
                id: islandLoader
                active: IslandPolicy.enabled
                component: NotchIsland {
                    screenOverride: monitorIslandScope.modelData
                }
            }
        }
    }
}
