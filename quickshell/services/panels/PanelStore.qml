pragma Singleton
import QtQuick
import Quickshell

// Registro de las pills que tienen panel (Island con body).
// Cada Island se registra sola; shell.qml solo pregunta si hay alguna abierta.
Singleton {
    id: root

    property var items: []
    // `p &&`: por si una pill se destruyó
    readonly property bool anyExpanded: items.some(p => p && p.expanded)

    function add(p) {
        if (!items.includes(p))
            items = items.concat([p]);
    }

    function remove(p) {
        if (items.includes(p))
            items = items.filter(x => x !== p);
    }

    // Un panel pegado (sticky: la petición de polkit) abierto no deja abrir otros: late y responde false
    function canOpen(p) {
        const held = items.find(x => x && x !== p && x.expanded && x.sticky);
        if (!held)
            return true;
        held.nudged();
        return false;
    }

    function closeOthers(except) {
        items.forEach(p => {
            if (p && p !== except && p.expanded && !p.sticky)
                p.expanded = false;
        });
    }

    // Esc: si la isla abierta sabe volver atrás (escapeBack), lo hace; si no, se cierra todo
    function escapePressed() {
        const open = items.filter(p => p && p.expanded);
        for (const p of open)
            if (p.escapeBack && p.escapeBack())
                return;
        closeAll();
    }

    // El panel pegado no se cierra (late)
    function closeAll() {
        items.forEach(p => {
            if (!p || !p.expanded)
                return;
            if (p.sticky)
                p.nudged();
            else
                p.expanded = false;
        });
    }
}
