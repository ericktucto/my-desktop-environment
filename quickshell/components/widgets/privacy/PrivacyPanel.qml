import QtQuick
import "../controlcenter/" as CC
import "../../../services/privacy/" as PS
import "../../../" as App

// El panel de la pill de privacidad: una fila por lo que está en uso (micrófono, cámara, pantalla) con las apps
// que lo usan. El micrófono se puede silenciar desde aquí (botón o tecla m).
Item {
    id: root

    readonly property var store: PS.PrivacyStore
    readonly property var cfg: App.Config.privacy

    implicitHeight: col.implicitHeight

    readonly property var rows: [
        {
            key: "mic",
            on: store.mic,
            glyph: store.micMuted ? cfg.glyphMicOff : cfg.glyphMic,
            color: store.micMuted ? App.Theme.grayDark : App.Theme.orange,
            label: store.micMuted ? "Micrófono silenciado" : "Micrófono",
            apps: store.micApps
        },
        {
            key: "camera",
            on: store.camera,
            glyph: cfg.glyphCamera,
            color: App.Theme.green,
            label: "Cámara",
            apps: store.cameraApps
        },
        {
            key: "screen",
            on: store.screen,
            glyph: cfg.glyphScreen,
            color: App.Theme.purple,
            label: "Pantalla compartida",
            apps: store.screenApps
        }
    ].filter(r => r.on)

    // El teclado funciona con el panel abierto
    focus: true
    onVisibleChanged: {
        if (visible)
            forceActiveFocus();
    }
    Keys.onPressed: event => {
        if (event.key === Qt.Key_M && store.mic) {
            store.toggleMic();
            event.accepted = true;
        }
    }

    Column {
        id: col
        width: parent.width
        spacing: 12

        Text {
            text: "En uso"
            color: App.Theme.white
            font.family: App.Config.fonts.text
            font.pixelSize: App.Config.fontSize.lg
            font.weight: Font.DemiBold
        }

        Repeater {
            model: root.rows

            Item {
                id: row
                required property var modelData
                width: col.width
                height: 40

                // El ícono en un círculo de su color
                Rectangle {
                    id: badge
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 36
                    height: 36
                    radius: 18
                    color: Qt.alpha(row.modelData.color, 0.18)
                    Text {
                        anchors.centerIn: parent
                        text: String.fromCodePoint(row.modelData.glyph)
                        color: row.modelData.color
                        font.family: App.Config.fonts.icons
                        font.pixelSize: App.Config.fontSize.iconLg
                    }
                }

                Column {
                    anchors.left: badge.right
                    anchors.leftMargin: 12
                    anchors.right: action.visible ? action.left : parent.right
                    anchors.rightMargin: action.visible ? 10 : 0
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        width: parent.width
                        text: row.modelData.label
                        color: App.Theme.white
                        font.family: App.Config.fonts.text
                        font.pixelSize: App.Config.fontSize.md
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Text {
                        width: parent.width
                        // La pantalla puede compartirse sin que se sepa a qué app va
                        text: row.modelData.apps.length > 0 ? root.store.names(row.modelData.apps) : "Una app la está usando"
                        color: App.Theme.gray
                        font.family: App.Config.fonts.text
                        font.pixelSize: App.Config.fontSize.sm
                        elide: Text.ElideRight
                    }
                }

                CC.Chip {
                    id: action
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: row.modelData.key === "mic"
                    label: root.store.micMuted ? "Activar" : "Silenciar"
                    onClicked: root.store.toggleMic()
                }
            }
        }
    }
}
