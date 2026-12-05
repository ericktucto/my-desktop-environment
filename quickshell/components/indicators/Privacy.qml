import QtQuick
import "../base" as Base
import "../widgets/privacy/" as PV
import "../../services/privacy/" as PS
import "../../services/settings/" as ST
import "../../" as App

// Privacidad en la barra: sale solo mientras una app usa el micrófono (naranja; gris si está silenciado), la
// cámara (verde) o comparte la pantalla (morado). Un clic la expande con las apps y el botón para silenciar el
// micrófono. Nada en uso: el panel se cierra solo.
Base.Island {
    id: root

    readonly property var store: PS.PrivacyStore
    readonly property var cfg: App.Config.privacy

    // Se ve (lo lee la barra para no dejar hueco cuando no)
    readonly property bool inBar: (ST.SettingsStore.pills.privacy ?? true) && (store.active || expanded)
    visible: inBar

    expandedWidth: App.Config.panel.privacyWidth
    expandedHeight: panel.implicitHeight + 2 * paddingContainer
    // El panel toma el foco por su cuenta (tecla m)
    preventFocus: true

    Connections {
        target: root.store
        function onActiveChanged() {
            if (!root.store.active && root.expanded)
                root.close();
        }
        function onTogglePanel() {
            if (root.expanded)
                root.close();
            else if (root.inBar)
                root.open();
        }
    }

    component Glyph: Text {
        anchors.verticalCenter: parent.verticalCenter
        font.family: App.Config.fonts.icons
        font.pixelSize: App.Config.fontSize.icon
    }

    Glyph {
        visible: root.store.mic
        text: String.fromCodePoint(root.store.micMuted ? root.cfg.glyphMicOff : root.cfg.glyphMic)
        color: root.store.micMuted ? App.Theme.grayDark : App.Theme.orange
    }
    Glyph {
        visible: root.store.camera
        text: String.fromCodePoint(root.cfg.glyphCamera)
        color: App.Theme.green
    }
    Glyph {
        visible: root.store.screen
        text: String.fromCodePoint(root.cfg.glyphScreen)
        color: App.Theme.purple
    }

    body: PV.PrivacyPanel {
        id: panel
        width: parent ? parent.width : 0
    }
}
