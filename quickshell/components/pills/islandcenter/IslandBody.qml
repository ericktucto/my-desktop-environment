import QtQuick
import Quickshell
import Quickshell.Io
import "../../widgets/applist" as A
import "../../widgets/wallpapers" as W
import "../../widgets/session" as SE
import "../../widgets/controlcenter" as CC
import "../../widgets/clipboard" as CB
import "../../widgets/recorder" as RC
import "../../widgets/productivity" as PR
import "../../widgets/productivity/tasks" as TKW
import "../../widgets/polkit" as PKW
import "../../../services/calendar" as CAL
import "../../../services/recorder" as RS
import "../../../services/bluetooth" as BTS
import "../../../services/network" as NTS
import "../../../services/session" as SS
import "../../../services/settings" as SET
import "../../../services/tasks" as TS
import "../../../services/timer" as TMS
import "../../../services/polkit" as PKS

Rectangle {
    anchors.fill: parent
    color: "transparent"

    property var root
    readonly property real controlHeight: control.implicitHeight
    readonly property real recorderHeight: recorderMenu.implicitHeight
    readonly property real productivityHeight: productivity.implicitHeight
    readonly property real productivityWidth: productivity.panelWidth
    readonly property real quickAddHeight: quickAdd.implicitHeight
    readonly property real polkitHeight: polkitPrompt.implicitHeight

    // Esc: en el centro de control vuelve atrás (renombrado → casillas) antes de cerrar la isla
    function escapeBack() {
        // La petición de polkit: Esc la cancela (la isla se cierra al terminar)
        if (root.current === 'polkit' && PKS.PolkitStore.showing) {
            PKS.PolkitStore.cancel();
            return true;
        }
        if (root.current === 'productivity')
            return productivity.back();
        if (root.current === 'wallpapers')
            return wallpapers.back();
        return root.current === 'control' && control.back();
    }

    // Abrir Productividad (clic en el reloj, Super+P o IPC): hoy y, si toca, actualizar
    function openProductivity() {
        CAL.CalendarStore.opened();
    }

    // Abrir el centro de control (clic derecho en el reloj o IPC): vuelve a leer lo que no avisa
    function refreshControl() {
        control.refresh();
    }

    A.AppList {
        visible: root.current === 'applist'
        anchors.fill: parent
        apps: DesktopEntries.applications.values.filter(a => !a.noDisplay && !a.hidden)
        onCloseRequested: root.close()
        IpcHandler {
            target: "stixshell@launcher"
            function toggle(mon: string): void {
                if (root.expanded && root.current === 'applist') {
                    root.close();
                    return;
                }
                root.current = 'applist';
                root.open();
            }
        }
    }
    W.Wallpapers {
        id: wallpapers
        visible: root.current === 'wallpapers'
        onClosed: root.close()
        IpcHandler {
            target: "stixshell@wallpaper"
            function toggle(mon: string): void {
                root.current = 'wallpapers';
                wallpapers.scanWallpapers();
                wallpapers.giveFocus();
                root.open();
            }
        }
    }
    SE.SessionMenu {
        visible: root.current === 'session'
        anchors.fill: parent
        onChosen: function (id) {
            root.close();
            SS.SessionStore.run(id);
        }
        IpcHandler {
            target: "stixshell@session"
            function toggle(mon: string): void {
                if (root.expanded && root.current === 'session') {
                    root.close();
                    return;
                }
                root.current = 'session';
                root.open();
            }
        }
    }
    CC.ControlCenter {
        id: control
        visible: root.current === 'control'
        width: parent.width
        onSessionRequested: {
            reset();
            root.current = 'session';
        }
        onCloseRequested: root.close()
        // Al cerrar la isla, el centro de control vuelve a las casillas y Bluetooth deja de buscar
        Connections {
            target: root
            function onClosed() {
                control.reset();
            }
        }
        // La vista de red se abre o se cierra desde el store (diálogo de archivos, selector de región, ícono de la barra)
        Connections {
            target: NTS.NetworkStore
            function onOpenPanel() {
                root.current = 'control';
                control.refresh();
                control.openNetwork();
                root.open();
            }
            function onClosePanel() {
                if (root.current === 'control')
                    root.close();
            }
        }
        // Una pregunta de emparejamiento (o el ícono de la barra) abre la vista de Bluetooth
        Connections {
            target: BTS.BluetoothStore
            function onOpenPanel() {
                root.current = 'control';
                control.refresh();
                control.openBluetooth();
                root.open();
            }
        }
        IpcHandler {
            target: "stixshell@controlcenter"
            function toggle(mon: string): void {
                if (root.expanded && root.current === 'control') {
                    root.close();
                    return;
                }
                root.current = 'control';
                control.refresh();
                root.open();
            }
        }
    }
    RC.RecorderMenu {
        id: recorderMenu
        visible: root.current === 'recorder'
        width: parent.width
        // El menú lo abre Super+G (IPC) o, tras elegir la carpeta, el propio grabador
        Connections {
            target: RS.RecorderStore
            function onOpenMenu() {
                root.current = 'recorder';
                root.open();
            }
            function onCloseMenu() {
                if (root.current === 'recorder')
                    root.close();
            }
        }
        // Super+G: abre o cierra el menú; con una grabación en curso (o la cuenta regresiva) la cancela o detiene
        IpcHandler {
            target: "stixshell@recorder"
            function toggle(mon: string): void {
                if (RS.RecorderStore.active || RS.RecorderStore.picking) {
                    RS.RecorderStore.stopOrCancel();
                    return;
                }
                if (root.expanded && root.current === 'recorder') {
                    root.close();
                    return;
                }
                root.current = 'recorder';
                root.open();
            }
            function stop(): void {
                RS.RecorderStore.stopOrCancel();
            }
        }
    }
    PR.Productivity {
        id: productivity
        visible: root.current === 'productivity'
        width: parent.width
        onCloseRequested: root.close()
        IpcHandler {
            target: "stixshell@productivity"
            function toggle(mon: string): void {
                if (root.expanded && root.current === 'productivity') {
                    root.close();
                    return;
                }
                root.current = 'productivity';
                CAL.CalendarStore.opened();
                root.open();
            }
            function refresh(): void {
                CAL.CalendarStore.refresh(true);
            }
            // Abre Productividad en esa pestaña: calendar | tasks
            function tab(name: string): void {
                if (!productivity.setTab(name))
                    return;
                root.current = 'productivity';
                if (name === "calendar")
                    CAL.CalendarStore.opened();
                root.open();
            }
        }
        // IPC stixshell@timer open: la pestaña Temporizador (o Cronómetro)
        Connections {
            target: TMS.TimerStore
            function onOpenRequested(tab) {
                if (!productivity.setTab(tab))
                    return;
                root.current = 'productivity';
                root.open();
            }
        }
        // IPC stixshell@tasks open: Tareas en la vista pedida ("" = la última)
        Connections {
            target: TS.TaskStore
            function onOpenRequested(view) {
                productivity.setTab("tasks");
                if (view !== "")
                    SET.SettingsStore.tasks.view = view;
                root.current = 'productivity';
                root.open();
            }
        }
    }
    // Quick add de tareas (Super+Shift+T): una línea en la isla
    TKW.QuickAdd {
        id: quickAdd
        visible: root.current === 'quickadd'
        width: parent.width
        onCloseRequested: root.close()
        Connections {
            target: TS.TaskStore
            function onQuickAddRequested() {
                if (root.expanded && root.current === 'quickadd') {
                    root.close();
                    return;
                }
                root.current = 'quickadd';
                root.open();
            }
        }
    }
    CB.ClipboardPanel {
        visible: root.current === 'clipboard'
        anchors.fill: parent
        onCloseRequested: root.close()
        IpcHandler {
            target: "stixshell@clipboard"
            function toggle(mon: string): void {
                if (root.expanded && root.current === 'clipboard') {
                    root.close();
                    return;
                }
                root.current = 'clipboard';
                root.open();
            }
        }
    }
    // La petición de polkit (una app pide permisos de administrador): se abre sola y queda pegada hasta que se
    // autoriza o se cancela
    PKW.PolkitPrompt {
        id: polkitPrompt
        visible: root.current === 'polkit'
        width: parent.width
        Connections {
            target: PKS.PolkitStore
            function onShowRequested() {
                root.current = 'polkit';
                root.open();
                polkitPrompt.giveFocus();
            }
            function onHideRequested() {
                if (root.current === 'polkit' && root.expanded)
                    root.close();
            }
        }
    }
}
