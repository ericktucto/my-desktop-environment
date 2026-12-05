pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Polkit
import "../lock/" as L
import "../sound/" as SND
import "../../" as App

// Agente de polkit de la shell: cuando una app pide permisos de administrador (pkexec, montar un disco…), polkit
// le pide a este agente la contraseña. La petición se muestra en la isla central (PolkitPrompt); con la pantalla
// bloqueada espera y aparece al desbloquear.
Singleton {
    id: store

    // La shell quedó registrada como el agente de la sesión (si otro agente llegó antes, queda en false)
    readonly property bool registered: agent.isRegistered
    // La petición en curso (AuthFlow) o null
    readonly property var flow: agent.flow
    readonly property bool pending: flow !== null && flow !== undefined && !flow.isCompleted
    // Se ve en la isla: hay petición y la pantalla no está bloqueada
    readonly property bool showing: pending && !L.LockStore.locked
    // Se envió la contraseña y polkit todavía no responde
    property bool checking: false
    // La última contraseña fue incorrecta (se borra al escribir de nuevo)
    property bool error: false
    // Cuenta de errores (para la sacudida)
    property int failures: 0

    readonly property string message: pending ? flow.message : ""
    readonly property string icon: pending ? flow.iconName : ""
    readonly property string actionId: pending ? flow.actionId : ""
    readonly property var identities: pending ? flow.identities : []
    readonly property var identity: pending ? flow.selectedIdentity : null
    // Lo escrito se puede ver (polkit pide algo que no es una contraseña)
    readonly property bool canSee: pending && flow.responseVisible
    // Los avisos de polkit que no son errores
    readonly property string notice: pending && !flow.supplementaryIsError ? flow.supplementaryMessage : ""

    // Pedir abrir y cerrar la isla; `nudge` = otro panel quiso abrirse con la petición a la vista (la isla late)
    signal showRequested
    signal hideRequested
    signal nudge

    onShowingChanged: showing ? showRequested() : hideRequested()

    function submit(text) {
        if (!pending || checking || !flow.isResponseRequired)
            return;
        checking = true;
        error = false;
        flow.submit(text);
    }

    function cancel() {
        if (pending)
            flow.cancelAuthenticationRequest();
    }

    function pickIdentity(i) {
        if (pending && identities[i])
            flow.selectedIdentity = identities[i];
    }

    function clearError() {
        error = false;
    }

    PolkitAgent {
        id: agent
        onAuthenticationRequestStarted: {
            store.checking = false;
            store.error = false;
            store.failures = 0;
            if (!L.LockStore.locked)
                SND.SoundStore.play("polkit");
        }
    }

    Connections {
        target: store.flow
        ignoreUnknownSignals: true
        function onAuthenticationFailed() {
            store.checking = false;
            store.error = true;
            store.failures++;
        }
        function onIsResponseRequiredChanged() {
            if (store.flow.isResponseRequired)
                store.checking = false;
        }
        function onIsCompletedChanged() {
            store.checking = false;
        }
    }

    // Al desbloquear con una petición pendiente, suena al aparecer
    Connections {
        target: L.LockStore
        function onLockedChanged() {
            if (!L.LockStore.locked && store.pending)
                SND.SoundStore.play("polkit");
        }
    }

    // Bloq Mayús y Bloq Num: los lee el bloqueo (hyprctl devices); aquí solo mientras se ve la petición
    Timer {
        interval: App.Config.lock.keyPoll
        running: store.showing
        repeat: true
        triggeredOnStart: true
        onTriggered: L.LockStore.refreshKeys()
    }

    // ── IPC ──
    // qs ipc call stixshell@polkit status | cancel | test
    IpcHandler {
        target: "stixshell@polkit"
        function status(): string {
            return (store.registered ? "registrado" : "sin registrar") + (store.pending ? " · petición: " + store.actionId : "");
        }
        function cancel(): void {
            store.cancel();
        }
        // Lanza una petición de prueba (no hace nada con permisos: `true`)
        function test(): void {
            Quickshell.execDetached(["pkexec", "--disable-internal-agent", "true"]);
        }
    }
}
