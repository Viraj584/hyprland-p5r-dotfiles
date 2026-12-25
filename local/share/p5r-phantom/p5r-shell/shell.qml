import QtQuick
import "./Layers" as Lay

QtObject {
    id: shellRoot

    property Lay.PhantomBar bar: Lay.PhantomBar {
        onOpenCalendar: { power.closeOverlay(); launcher.closeOverlay(); control.closeOverlay(); keybinds.closeOverlay(); calendar.toggleOverlay() }
        onOpenPower: { calendar.closeOverlay(); launcher.closeOverlay(); control.closeOverlay(); keybinds.closeOverlay(); power.toggleOverlay() }
        onOpenLauncher: { calendar.closeOverlay(); power.closeOverlay(); control.closeOverlay(); keybinds.closeOverlay(); launcher.toggleOverlay("apps") }
        onOpenSwitcher: { calendar.closeOverlay(); power.closeOverlay(); control.closeOverlay(); keybinds.closeOverlay(); launcher.toggleOverlay("windows") }
        onOpenControl: { calendar.closeOverlay(); power.closeOverlay(); launcher.closeOverlay(); keybinds.closeOverlay(); control.toggleOverlay() }
        onOpenKeybinds: { calendar.closeOverlay(); power.closeOverlay(); launcher.closeOverlay(); control.closeOverlay(); keybinds.toggleOverlay() }
    }

    property Lay.PhantomClock clockHud: Lay.PhantomClock {
        onCalendarClicked: calendar.openOverlay()
        onPowerClicked: power.openOverlay()
    }

    property Lay.PhantomStereo stereo: Lay.PhantomStereo {}
    property Lay.PhantomOSD osd: Lay.PhantomOSD {}
    property Lay.PhantomCalendar calendar: Lay.PhantomCalendar {}
    property Lay.PhantomPower power: Lay.PhantomPower {}
    property Lay.PhantomLauncher launcher: Lay.PhantomLauncher {}
    property Lay.PhantomControl control: Lay.PhantomControl {}
    property Lay.PhantomKeybinds keybinds: Lay.PhantomKeybinds {}
    property Lay.PhantomCutIn cutIn: Lay.PhantomCutIn {}

    property Connections ipcConn: Connections {
        target: P5R
        function onIpcCommand(cmd) {
            if (cmd === "calendar") {
                power.closeOverlay(); launcher.closeOverlay(); control.closeOverlay(); keybinds.closeOverlay()
                calendar.toggleOverlay()
            } else if (cmd === "power") {
                calendar.closeOverlay(); launcher.closeOverlay(); control.closeOverlay(); keybinds.closeOverlay()
                power.toggleOverlay()
            } else if (cmd === "launcher") {
                calendar.closeOverlay(); power.closeOverlay(); control.closeOverlay(); keybinds.closeOverlay()
                launcher.toggleOverlay("apps")
            } else if (cmd === "switcher") {
                calendar.closeOverlay(); power.closeOverlay(); control.closeOverlay(); keybinds.closeOverlay()
                launcher.toggleOverlay("windows")
            } else if (cmd === "control") {
                calendar.closeOverlay(); power.closeOverlay(); launcher.closeOverlay(); keybinds.closeOverlay()
                control.toggleOverlay()
            } else if (cmd === "keybinds") {
                calendar.closeOverlay(); power.closeOverlay(); launcher.closeOverlay(); control.closeOverlay()
                keybinds.toggleOverlay()
            } else if (cmd === "hud-toggle") {
                clockHud.toggleHud()
            } else if (cmd === "close") {
                calendar.closeOverlay(); power.closeOverlay(); launcher.closeOverlay(); control.closeOverlay(); keybinds.closeOverlay()
            }
        }
        function onCutInRequested(headline, subline) {
            cutIn.trigger(headline, subline)
        }
    }
}
