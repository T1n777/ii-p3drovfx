pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

/**
 * Anti-flashbang is one of the shaders `ScreenShader` offers, so this is kept only
 * as the name its existing callers already use. Everything goes through
 * `ScreenShader` so the two can never fight over `decoration:screen_shader`.
 */
Singleton {
    id: root

    readonly property string shaderName: "anti-flashbang"
    readonly property string weakShaderName: "anti-flashbang-weak"
    readonly property bool weak: ScreenShader.activeName === root.weakShaderName
    readonly property bool enabled: root.weak || ScreenShader.activeName === root.shaderName

    function enable() {
        ScreenShader.apply(root.shaderName);
    }

    function enableWeak() {
        ScreenShader.apply(root.weakShaderName);
    }

    function disable() {
        ScreenShader.clear();
    }

    function toggle() {
        if (root.enabled)
            root.disable();
        else
            root.enable();
    }

    function cycle() {
        if (!root.enabled)
            root.enableWeak();
        else if (root.weak)
            root.enable();
        else
            root.disable();
    }
}
