pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "../audio/" as AU
import "../settings/" as ST
import "../../" as App

// Indicadores de privacidad: qué apps usan el micrófono, la cámara o comparten la pantalla. Todo llega por eventos:
// - Micrófono: los enlaces de PipeWire de un micrófono a la app que graba (los medidores de nivel no cuentan).
// - Cámara: los enlaces de PipeWire de la cámara (las apps que la piden por el portal) y scripts/camera-watch.py,
//   que avisa cuando una app abre /dev/video* directamente (Chrome, Firefox, Zoom…).
// - Pantalla: las fuentes de video de PipeWire que no son cámaras (el portal de Hyprland las crea al compartir) y
//   las apps enlazadas a ellas. La grabación de la shell ya tiene su pill.
Singleton {
    id: store

    // Con la pill apagada en Preferencias no se vigila nada
    readonly property bool enabled: ST.SettingsStore.pills.privacy ?? true

    readonly property var groups: enabled ? Pipewire.linkGroups.values : []
    readonly property var videoSources: enabled ? Pipewire.nodes.values.filter(n => n.type === PwNodeType.VideoSource) : []
    readonly property var cameraNodes: videoSources.filter(n => isCamera(n))
    readonly property var screenNodes: videoSources.filter(n => !isCamera(n))

    // Los enlaces que importan, antes de leer las propiedades de la app (que piden seguir al nodo)
    readonly property var micGroups: groups.filter(g => g.source && g.target && g.target.isStream && isMic(g.source))
    readonly property var cameraGroups: groups.filter(g => g.source && g.target && cameraNodes.includes(g.source))
    readonly property var screenGroups: groups.filter(g => g.source && g.target && screenNodes.includes(g.source))

    PwObjectTracker {
        objects: store.micGroups.concat(store.cameraGroups, store.screenGroups).map(g => g.target)
    }

    // Lo que avisa camera-watch.py: [{ pid, name }]
    property var cameraHolders: []

    // [{ name, icon }] por cada tipo, sin repetir
    readonly property var micApps: unique(micGroups.filter(g => g.target.properties["stream.monitor"] !== "true").map(g => nodeApp(g.target)))
    readonly property var cameraApps: unique(cameraGroups.map(g => nodeApp(g.target)).concat(cameraHolders.map(h => app(h.name, h.name))))
    readonly property var screenApps: unique(screenGroups.map(g => nodeApp(g.target)))

    readonly property bool mic: micApps.length > 0
    readonly property bool camera: cameraApps.length > 0
    readonly property bool screen: screenNodes.length > 0
    readonly property bool active: mic || camera || screen

    // El micrófono de siempre está silenciado (las apps no oyen nada)
    readonly property bool micMuted: AU.AudioStore.source?.audio?.muted ?? false

    // Abrir o cerrar el panel de la pill (IPC)
    signal togglePanel

    function toggleMic() {
        if (AU.AudioStore.source)
            AU.AudioStore.toggleMute(AU.AudioStore.source);
    }

    // Las cámaras de PipeWire salen de v4l2 o libcamera; cualquier otra fuente de video es una pantalla compartida
    function isCamera(n) {
        return /^(v4l2|libcamera)_/.test(n.name);
    }
    // Un micrófono: una fuente de audio que no es de una app (la salida de una app también es «fuente»)
    function isMic(n) {
        return !n.isStream && (n.type & PwNodeType.Audio) && (n.type & PwNodeType.Source);
    }

    // El nombre bonito y el ícono de la app (del .desktop, si se encuentra)
    function app(key, fallback) {
        const entry = key ? DesktopEntries.heuristicLookup(key) : null;
        return {
            name: entry?.name || fallback || key || "Una app",
            icon: entry?.icon ?? ""
        };
    }
    function nodeApp(n) {
        const p = n.properties ?? {};
        const name = p["application.name"] || n.description || n.nickname || n.name;
        return app(p["application.process.binary"] || p["application.id"] || name, name);
    }
    function unique(list) {
        const seen = {};
        return list.filter(a => {
            const k = a.name.toLowerCase();
            if (seen[k])
                return false;
            seen[k] = true;
            return true;
        });
    }
    function names(list) {
        return list.map(a => a.name).join(", ");
    }

    // ── La cámara: camera-watch.py (por eventos; si se cae, vuelve a lanzarse) ──
    property bool watcherAlive: true
    Process {
        running: store.enabled && store.watcherAlive
        command: ["python3", Quickshell.shellPath("scripts/camera-watch.py"), String(App.Config.privacy.debounce)]
        stdout: SplitParser {
            onRead: line => {
                try {
                    store.cameraHolders = JSON.parse(line);
                } catch (e) {}
            }
        }
        onExited: {
            store.cameraHolders = [];
            store.watcherAlive = false;
            revive.restart();
        }
    }
    Timer {
        id: revive
        interval: App.Config.privacy.revive
        onTriggered: store.watcherAlive = true
    }

    // ── IPC ──
    // qs ipc call stixshell@privacy status | toggle (abre o cierra el panel, si hay algo en uso)
    IpcHandler {
        target: "stixshell@privacy"
        function toggle(): void {
            store.togglePanel();
        }
        function status(): string {
            const part = (label, on, list) => label + ": " + (on ? (store.names(list) || "sí") : "no");
            return [part("micrófono", store.mic, store.micApps) + (store.micMuted ? " (silenciado)" : ""), part("cámara", store.camera, store.cameraApps), part("pantalla", store.screen, store.screenApps)].join(" · ");
        }
    }
}
