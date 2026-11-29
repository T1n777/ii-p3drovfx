import QsGreet

// Drop-in replacement for modules/common/panels/lock/LockContext.qml inside
// the prepared greeter shell tree so LockSurface's typed contract + biometrics
// & power properties resolve cleanly on greetd.
GreeterLockContext {
    id: root

    enum ActionEnum {
        Unlock = 0,
        Poweroff = 1,
        Reboot = 2
    }

    readonly property int fingerprintMaxTries: 3
    property int fingerprintTriesLeft: 3
    readonly property bool fingerprintUnavailable: false
    readonly property bool fingerprintIndicatorVisible: GreeterConfig.fingerprintEnabled
    readonly property bool faceIdIndicatorVisible: false
    readonly property bool faceIdVerifying: false

    signal fingerprintFailed()
    signal faceIdFailed()
    signal faceIdSucceeded()

    function tryFaceUnlock(): void {}

    onUnlocked: action => {
        if (action === LockContext.ActionEnum.Poweroff)
            Power.poweroff();
        else if (action === LockContext.ActionEnum.Reboot)
            Power.reboot();
    }
}
