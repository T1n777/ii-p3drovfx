import QtQuick
import QsGreet
import qs.modules.common.panels.lock
import qs.modules.ii.lock

// quickshell-greetd adapter loaded inside the prepared greeter theme tree as _qsgreet-main.qml.
Item {
    id: root
    anchors.fill: parent

    property string themeError: ""
    property bool powerEnabled: GreeterConfig.powerEnabled

    LockContext {
        id: greeterContext
    }

    GreeterSurface {
        id: surface
        anchors.fill: parent
        context: greeterContext
        sessionLabel: Sessions.selectedName
        sessionCount: Sessions.count
        userLabel: Users.displayName
        userCount: Users.count
        statusMessage: Auth.errorText.length > 0 ? Auth.errorText : Auth.infoMessage
        powerEnabled: GreeterConfig.powerEnabled
        onCycleSessionRequested: Sessions.cycle()
        onCycleUserRequested: Users.cycle()
    }

    Connections {
        target: greeterContext
        function onShouldReFocus() {
            surface.forceActiveFocus();
        }
    }

    function forceActiveFocus() {
        surface.forceActiveFocus();
    }
}
