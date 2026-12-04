pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

/**
 * Slim SoundService stand-in for standalone apps: supports alarm sound previews
 * without scanning system sound themes in every standalone app process.
 */
Singleton {
    id: root

    function preview(themeId, events): void {}

    function previewFile(path): void {
        const clean = String(path ?? "").replace(/^file:\/\//, "").trim();
        if (!clean)
            return;
        Quickshell.execDetached([
            "sh", "-c",
            'command -v pw-play >/dev/null 2>&1 && exec pw-play "$1"; command -v paplay >/dev/null 2>&1 && exec paplay "$1"',
            "--", clean
        ]);
    }
}
