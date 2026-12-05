import QtQuick
import Quickshell
import "../controlcenter/" as CC
import "../../../services/polkit/" as PK
import "../../../services/lock/" as L
import "../../../" as App

// La petición de polkit en la isla: una app pide permisos de administrador. Muestra el ícono y el mensaje de la app,
// la contraseña (con el ojo para verla), los avisos de Bloq Mayús y Bloq Num, los detalles plegados (la acción y
// quién autoriza) y Cancelar / Autorizar.
// Teclas: Enter autoriza · Esc cancela · Alt+D detalles · Ctrl+H muestra la contraseña.
Item {
    id: root

    readonly property var store: PK.PolkitStore
    readonly property var cfg: App.Config.polkit
    readonly property bool caps: L.LockStore.capsLock
    readonly property bool numpad: L.LockStore.numpadHint
    // Teclas del bloque numérico que llegan como flechas, Inicio… con Bloq Num apagado
    readonly property var numpadKeys: [Qt.Key_Insert, Qt.Key_End, Qt.Key_Down, Qt.Key_PageDown, Qt.Key_Left, Qt.Key_Clear, Qt.Key_Right, Qt.Key_Home, Qt.Key_Up, Qt.Key_PageUp, Qt.Key_Delete]
    property bool reveal: false
    property bool details: false

    // La línea de avisos: el error, «Verificando…», las teclas o el aviso de polkit
    readonly property string status: {
        if (store.error)
            return "Contraseña incorrecta";
        if (store.checking)
            return "Verificando…";
        const parts = [];
        if (caps)
            parts.push("Bloq Mayús activado");
        if (numpad)
            parts.push("Bloq Num desactivado");
        if (parts.length > 0)
            return parts.join(" · ");
        return store.notice;
    }
    readonly property bool keyHint: !store.error && !store.checking && (caps || numpad)

    implicitHeight: col.implicitHeight

    function giveFocus() {
        input.forceActiveFocus();
    }

    function submit() {
        if (input.text !== "")
            store.submit(input.text);
    }

    // Una petición nueva empieza limpia; al terminar no queda la contraseña en memoria
    Connections {
        target: root.store
        function onShowRequested() {
            input.text = "";
            root.reveal = false;
            root.details = false;
            L.LockStore.clearNumpad();
        }
        function onHideRequested() {
            input.text = "";
        }
        function onFailuresChanged() {
            if (root.store.failures === 0)
                return;
            input.text = "";
            root.giveFocus();
            shakeAnim.restart();
        }
    }

    onVisibleChanged: {
        if (visible)
            Qt.callLater(root.giveFocus);
    }

    transform: Translate {
        id: shake
    }
    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: shake; property: "x"; to: -12; duration: root.cfg.shake / 6 }
        NumberAnimation { target: shake; property: "x"; to: 12; duration: root.cfg.shake / 3 }
        NumberAnimation { target: shake; property: "x"; to: -6; duration: root.cfg.shake / 3 }
        NumberAnimation { target: shake; property: "x"; to: 0; duration: root.cfg.shake / 6 }
    }

    component Glyph: Text {
        color: App.Theme.white
        font.family: App.Config.fonts.icons
    }

    Column {
        id: col
        width: parent.width
        spacing: 12

        // ── El ícono de la app y su mensaje ──
        Row {
            width: parent.width
            spacing: 14

            Item {
                id: iconBox
                width: 40
                height: 40
                readonly property string path: root.store.icon !== "" ? Quickshell.iconPath(root.store.icon, true) : ""
                Image {
                    id: iconImg
                    anchors.fill: parent
                    visible: iconBox.path !== "" && status === Image.Ready
                    source: iconBox.path
                    sourceSize.width: 40
                    sourceSize.height: 40
                    smooth: true
                }
                // Sin ícono de la app: un candado
                Glyph {
                    anchors.centerIn: parent
                    visible: !iconImg.visible
                    text: String.fromCodePoint(0xf033e)
                    color: App.Theme.primary
                    font.pixelSize: 30
                }
            }

            Column {
                width: parent.width - iconBox.width - parent.spacing
                spacing: 4
                Text {
                    width: parent.width
                    text: "Se necesita autorización"
                    color: App.Theme.white
                    font.family: App.Config.fonts.text
                    font.pixelSize: App.Config.fontSize.lg
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: root.store.message
                    color: App.Theme.gray
                    font.family: App.Config.fonts.text
                    font.pixelSize: App.Config.fontSize.sm
                    wrapMode: Text.Wrap
                    maximumLineCount: root.cfg.messageLines
                    elide: Text.ElideRight
                }
            }
        }

        // ── Quién autoriza (solo con más de un administrador) ──
        Flow {
            width: parent.width
            spacing: 6
            visible: root.store.identities.length > 1
            Repeater {
                model: root.store.identities
                CC.Chip {
                    required property var modelData
                    required property int index
                    height: 28
                    radius: 14
                    label: modelData.displayName
                    selected: root.store.identity === modelData
                    onClicked: root.store.pickIdentity(index)
                }
            }
        }

        // ── La contraseña ──
        Rectangle {
            id: field
            width: parent.width
            height: 42
            radius: height / 2
            color: App.Theme.surface
            border.width: 2
            border.color: root.store.error ? App.Theme.red : (root.caps ? App.Theme.amber : (input.activeFocus ? App.Theme.primary : App.Theme.border))
            Behavior on border.color {
                ColorAnimation {
                    duration: App.Config.anim.control
                }
            }

            TextInput {
                id: input
                anchors.left: parent.left
                anchors.leftMargin: 18
                anchors.right: eye.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                echoMode: root.reveal || root.store.canSee ? TextInput.Normal : TextInput.Password
                passwordCharacter: "•"
                readOnly: root.store.checking
                color: App.Theme.white
                selectionColor: App.Theme.primary
                selectedTextColor: App.Theme.onPrimary
                font.family: App.Config.fonts.text
                font.pixelSize: App.Config.fontSize.md
                clip: true
                focus: true

                Keys.onReturnPressed: root.submit()
                Keys.onEnterPressed: root.submit()
                Keys.onEscapePressed: root.store.cancel()
                onTextEdited: root.store.clearError()
                onTextChanged: {
                    if (text === "")
                        L.LockStore.clearNumpad();
                }
                Keys.onPressed: event => {
                    if ((event.modifiers & Qt.AltModifier) && event.key === Qt.Key_D) {
                        root.details = !root.details;
                        event.accepted = true;
                        return;
                    }
                    if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_H) {
                        root.reveal = !root.reveal;
                        event.accepted = true;
                        return;
                    }
                    // Bloq Mayús y Bloq Num (el evento sigue su camino) y el teclado numérico con Bloq Num apagado
                    L.LockStore.keyPressed(event.key);
                    if (event.modifiers & Qt.KeypadModifier)
                        L.LockStore.noteNumpad(root.numpadKeys.indexOf(event.key) >= 0);
                }
            }
            Text {
                anchors.left: input.left
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: "Contraseña"
                color: App.Theme.placeholder
                font.family: App.Config.fonts.text
                font.pixelSize: App.Config.fontSize.md
            }

            // El ojo: ver lo escrito
            Rectangle {
                id: eye
                anchors.right: parent.right
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                width: 32
                height: 32
                radius: 16
                visible: !root.store.canSee
                color: eyeMouse.containsMouse ? App.Theme.surfaceActive : "transparent"
                Glyph {
                    anchors.centerIn: parent
                    text: String.fromCodePoint(root.reveal ? 0xf0209 : 0xf0208)
                    color: root.reveal ? App.Theme.primary : App.Theme.gray
                    font.pixelSize: App.Config.fontSize.iconLg
                }
                MouseArea {
                    id: eyeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.reveal = !root.reveal;
                        root.giveFocus();
                    }
                }
            }
        }

        // ── Avisos ──
        Row {
            height: App.Config.fontSize.sm + 6
            spacing: 6
            visible: root.status !== ""
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.keyHint
                text: String.fromCodePoint(root.caps ? 0xf0632 : 0xf03a0)
                color: App.Theme.amber
                font.pixelSize: App.Config.fontSize.md
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.status
                color: root.store.error ? App.Theme.red : (root.keyHint ? App.Theme.amber : App.Theme.gray)
                font.family: App.Config.fonts.text
                font.pixelSize: App.Config.fontSize.sm
            }
        }

        // ── Detalles ──
        Column {
            width: parent.width
            spacing: 4
            visible: root.details

            Repeater {
                model: [
                    { label: "Acción", value: root.store.actionId },
                    { label: "Usuario", value: root.store.identity ? root.store.identity.displayName : "" }
                ]
                Row {
                    required property var modelData
                    width: parent.width
                    spacing: 10
                    visible: modelData.value !== ""
                    Text {
                        width: 70
                        text: parent.modelData.label
                        color: App.Theme.subtext
                        font.family: App.Config.fonts.text
                        font.pixelSize: App.Config.fontSize.sm
                    }
                    Text {
                        width: parent.width - 80
                        text: parent.modelData.value
                        color: App.Theme.white
                        font.family: App.Config.fonts.mono
                        font.pixelSize: App.Config.fontSize.sm
                        wrapMode: Text.WrapAnywhere
                    }
                }
            }
        }

        // ── Detalles › · Cancelar · Autorizar ──
        Item {
            width: parent.width
            height: 32

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: root.details ? "Detalles ‹" : "Detalles ›"
                color: detailsMouse.containsMouse ? App.Theme.white : App.Theme.gray
                font.family: App.Config.fonts.text
                font.pixelSize: App.Config.fontSize.sm
                MouseArea {
                    id: detailsMouse
                    anchors.fill: parent
                    anchors.margins: -6
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.details = !root.details;
                        root.giveFocus();
                    }
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                opacity: root.store.checking ? 0.5 : 1
                enabled: !root.store.checking

                CC.Chip {
                    label: "Cancelar"
                    onClicked: root.store.cancel()
                }
                CC.Chip {
                    label: "Autorizar"
                    selected: true
                    opacity: input.text === "" ? 0.6 : 1
                    onClicked: root.submit()
                }
            }
        }
    }
}
