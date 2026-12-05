pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../../" as App

// Ajustes del usuario en ~/.config/stixshell/settings.json (fuera del repo, editable a mano).
// Los valores por defecto salen de Config.qml; el archivo solo recuerda lo que cambias.
// Los cambios aplican al instante, se guardan solos y las ediciones a mano se recargan.
Singleton {
    id: store

    readonly property string dir: Quickshell.env("HOME") + "/.config/stixshell"
    readonly property string filePath: dir + "/settings.json"

    // Acceso corto: SettingsStore.idle.battery.lock, SettingsStore.low.warn, SettingsStore.profiles.battery…
    readonly property var idle: data.idle
    readonly property var low: data.low
    readonly property var profiles: data.profiles
    readonly property var launcher: data.launcher
    readonly property var recorder: data.recorder
    readonly property var bluetooth: data.bluetooth
    readonly property var screenshot: data.screenshot
    readonly property var theme: data.theme
    readonly property var nightLight: data.nightLight
    readonly property var calendar: data.calendar
    readonly property var tasks: data.tasks
    readonly property var timer: data.timer
    readonly property var appearance: data.appearance
    readonly property var island: data.island
    readonly property var pills: data.pills
    readonly property var accounts: data.accounts
    readonly property var sounds: data.sounds
    readonly property var keybinds: data.keybinds
    readonly property var displays: data.displays
    readonly property var bar: data.bar
    readonly property var wsPill: data.wsPill
    readonly property var windowPill: data.windowPill
    readonly property var notifPill: data.notifPill
    readonly property var clock: data.clock
    readonly property var notifications: data.notifications
    readonly property var lock: data.lock
    readonly property var apps: data.apps
    readonly property var workspaces: data.workspaces

    // ── Valores del archivo (con los de Config como inicio) ──
    property JsonAdapter data: JsonAdapter {
        property JsonObject idle: JsonObject {
            property JsonObject battery: JsonObject {
                property int dim: App.Config.idle.battery.dim
                property int lock: App.Config.idle.battery.lock
                property int screenOff: App.Config.idle.battery.screenOff
                property int suspend: App.Config.idle.battery.suspend
            }
            property JsonObject ac: JsonObject {
                property int dim: App.Config.idle.ac.dim
                property int lock: App.Config.idle.ac.lock
                property int screenOff: App.Config.idle.ac.screenOff
                property int suspend: App.Config.idle.ac.suspend
            }
            property real dimLevel: App.Config.idle.dimLevel
        }
        property JsonObject low: JsonObject {
            property int warn: App.Config.idle.lowBattery.warn
            property int critical: App.Config.idle.lowBattery.critical
            property int suspend: App.Config.idle.lowBattery.suspend
        }
        property JsonObject launcher: JsonObject {
            property int maxResults: App.Config.launcher.maxResults     // resultados que muestra la búsqueda
            property int historyMax: App.Config.launcher.historyMax     // comandos de t: que recuerda
            // ids de .desktop (se reasigna el arreglo entero para que se guarde)
            property var favorites: []
        }
        property JsonObject bluetooth: JsonObject {
            property bool enabled: true     // si lo dejaste apagado, la shell lo apaga al arrancar
        }
        property JsonObject recorder: JsonObject {
            property string folder: ""      // vacío = ~/Vídeos/Grabaciones
            property string target: ""      // nombre del monitor o "region"; vacío = el primero
            property bool internal: true
            property bool mic: false
        }
        property JsonObject screenshot: JsonObject {
            property string folder: ""      // vacío = ~/Imágenes/Capturas
            property string mode: "area"    // area | window | screen | text
            property bool editor: false
            property int delay: 0           // segundos antes de congelar la pantalla (0, 3 o 5)
            property string tool: "arrow"
            property int color: 0           // posición en Config.screenshot.colors
            property int size: 1            // posición en Config.screenshot.strokes
            property bool fill: false       // rectángulos y elipses rellenos
            property bool textBackground: false
            property bool blur: false       // false = pixelar, true = difuminar
        }
        property JsonObject theme: JsonObject {
            property string mode: ""                        // scheme (colores del wallpaper) | custom (acento propio); «accent» (de antes) se lee como scheme; vacío = se deduce de dynamic
            property string color: "#2979ff"                // el acento propio
            property bool dynamic: true                     // solo para la migración (antes: colores según el wallpaper)
            property string intensity: "vivid"              // qué tan teñido sale el fondo: tinted (Sutil) | vivid (Intensa)
            property var combos: ({})                       // ruta del wallpaper → combinación elegida (se reasigna el objeto entero para que se guarde)
            property JsonObject apps: JsonObject {          // apps que también toman el fondo de la paleta (el acento lo toman todas)
                property bool kitty: false
                property bool gtk: false
            }
        }
        property JsonObject nightLight: JsonObject {
            property bool enabled: false
            property string mode: "sun"                     // sun (atardecer a amanecer) | custom (horas fijas) | always
            property int temperature: App.Config.nightLight.temperature
            property string start: App.Config.nightLight.start
            property string end: App.Config.nightLight.end
            property string latitude: ""                    // vacío = de la zona horaria
            property string longitude: ""
            property real pausedUntil: 0                    // ms desde 1970; la pausa vuelve sola
        }
        property JsonObject calendar: JsonObject {
            property string view: "month"                   // month | week | days3 | day
            property int refresh: 0                         // minutos entre actualizaciones; 0 = al abrir, al iniciar y al despertar
            property string timeZone: ""                    // vacío = la del sistema
            property string holidays: App.Config.calendar.holidays   // id del calendario público de feriados; vacío = sin feriados
        }
        property JsonObject tasks: JsonObject {
            property string view: "today"                   // today | upcoming | inbox | board | done | project:<id> | tag:<nombre>
            property string sort: "manual"                  // manual | due | priority
            property string lastTab: "calendar"             // calendar | tasks | timer | stopwatch
            property string lastSummary: ""                 // AAAA-MM-DD del último resumen de la mañana
            property int upcomingDays: App.Config.tasks.upcomingDays    // días de la vista Próximos
            property int summaryHour: App.Config.tasks.summaryHour      // hora desde la que sale el resumen; 24 = sin resumen
            property int archiveDays: App.Config.tasks.archiveDays      // lo hecho hace más se archiva
        }
        property JsonObject timer: JsonObject {
            property string sound: "system"                 // system (alarm-clock-elapsed) o la ruta de un archivo de audio
            property var presets: App.Config.timer.presets.slice()      // tiempos rápidos (min)
            property JsonObject pomodoro: JsonObject {
                property int work: App.Config.timer.pomodoro.work
                property int shortBreak: App.Config.timer.pomodoro.short
                property int longBreak: App.Config.timer.pomodoro.long
                property int every: App.Config.timer.pomodoro.every
            }
        }
        property JsonObject profiles: JsonObject {
            property string battery: App.Config.profiles.battery
            property string ac: App.Config.profiles.ac
        }
        // Qué hace cada clic y la rueda sobre la isla central (ids de services/actions/ActionRunner.qml)
        property JsonObject island: JsonObject {
            property string left: "productivity"
            property string right: "control"
            property string middle: "none"
            property string wheel: "volume"
            property string shiftWheel: "brightness"
        }
        // Qué pills se ven en la barra (las que dependen de algo, como la red o Bluetooth, además lo necesitan)
        property JsonObject pills: JsonObject {
            property bool activeWindow: true
            property bool zoom: true
            property bool privacy: true
            property bool tray: true
            property bool network: true
            property bool bluetooth: true
            property bool battery: true
            property bool notifications: true
        }
        // Clics y rueda de otras pills (ids de ActionRunner). El clic izquierdo de Workspaces va al punto y el de
        // Notificaciones abre el historial: no cambian.
        property JsonObject wsPill: JsonObject {
            property string right: "workspaces"
            property string middle: "none"
            property string wheel: "workspace"
        }
        property JsonObject windowPill: JsonObject {
            property string left: "windowApp"
            property string right: "windowMenu"
            property string middle: "closeWindow"
        }
        property JsonObject notifPill: JsonObject {
            property string right: "dnd"
            property string middle: "none"
        }
        // Orden de las pills de la barra (ids; se reasigna el arreglo entero para que se guarde)
        property JsonObject bar: JsonObject {
            property var left: ["workspaces", "activeWindow", "zoom"]
            property var right: ["privacy", "tray", "network", "bluetooth", "battery", "notifications"]
        }
        // Pantallas: lo último aplicado a cada monitor y un perfil por cada conjunto de monitores conectados
        property JsonObject displays: JsonObject {
            property var monitors: ({})
            property var profiles: ({})
            property bool auto: true        // aplicar el perfil solo al conectar o quitar un monitor
            property var sides: ({})        // conjunto de monitores → lado donde quedó el externo (left | right | top | bottom)
        }
        // Atajos cambiados por el usuario: id (la combinación de fábrica) → combinación nueva, o false = quitado
        property JsonObject keybinds: JsonObject {
            property var overrides: ({})
        }
        // Sonidos del sistema (services/sound): interruptor general, volumen y, por evento, { on, sound }
        property JsonObject sounds: JsonObject {
            property bool enabled: true
            property real volume: 0.8
            property var events: ({})
            property var apps: ({})         // app → sonido propio de sus notificaciones
        }
        property JsonObject accounts: JsonObject {
            property string githubClientId: ""      // client_id de una OAuth App de GitHub con «Device flow» activado
        }
        property JsonObject clock: JsonObject {
            property bool hour12: true      // 12 h con AM/PM; apagado = 24 h
            property bool seconds: false
            property string dateFormat: "text"  // text (lun 16 nov) | dmy | mdy | iso
        }
        property JsonObject notifications: JsonObject {
            property int timeout: App.Config.notifications.popupTimeout / 1000     // s que dura un popup si la app no indica uno
            property int maxPopups: App.Config.notifications.maxPopups
            property JsonObject dndSchedule: JsonObject {
                property bool enabled: false
                property string from: "22:00"
                property string to: "07:00"
            }
            property var muted: []          // nombres de app sin popup ni sonido
        }
        property JsonObject lock: JsonObject {
            property real blur: App.Config.lock.blur
            property real dim: App.Config.lock.dim
            property bool notifications: true
            property bool media: true
        }
        property JsonObject workspaces: JsonObject {
            property int count: App.Config.workspaces.count     // 1 a 10
            property string style: "dots"                       // estilo de la pill de workspaces
        }
        property JsonObject apps: JsonObject {
            property string terminal: ""    // vacío = kitty
            property string browser: ""     // vacío = el del sistema (xdg-open)
            property string files: ""       // vacío = el del sistema (xdg-open)
            property string terminalCmd: ""
            property string browserCmd: ""
            property string filesCmd: ""
        }
        property JsonObject appearance: JsonObject {
            property bool animations: true                  // false = sin animaciones (todas las duraciones en 0)
            property string wallpaperDir: ""                // vacío = Config.wallpaperPicker.dir
        }
    }

    // Preferencias → Apariencia → Animaciones
    Binding {
        target: App.Config
        property: "animScale"
        value: store.data.appearance.animations ? 1 : 0
    }

    // true mientras se cambian varios valores seguidos: se guarda una sola vez al final
    property bool batching: false

    // Vuelve a los valores de Config.qml
    function reset() {
        batching = true;
        const d = App.Config.idle;
        for (const src of ["battery", "ac"])
            for (const k of ["dim", "lock", "screenOff", "suspend"])
                data.idle[src][k] = d[src][k];
        data.idle.dimLevel = d.dimLevel;
        for (const k of ["warn", "critical", "suspend"])
            data.low[k] = d.lowBattery[k];
        for (const k of ["battery", "ac"])
            data.profiles[k] = App.Config.profiles[k];
        batching = false;
        file.selfWriteRestart();
        file.writeAdapter();
    }

    // Las pills de cada lado, en orden: lo guardado sin ids repetidos ni desconocidos; las que falten (una pill nueva)
    // entran en su lugar de fábrica, tras la que tienen delante
    readonly property var barDefaults: ({
            left: ["workspaces", "activeWindow", "zoom"],
            right: ["privacy", "tray", "network", "bluetooth", "battery", "notifications"]
        })
    function barOrder(side) {
        const def = barDefaults[side];
        const list = (data.bar[side] ?? []).filter((id, i, a) => def.includes(id) && a.indexOf(id) === i);
        def.forEach((id, k) => {
            if (list.includes(id))
                return;
            const before = def.slice(0, k).reverse().find(b => list.includes(b));
            list.splice(before ? list.indexOf(before) + 1 : 0, 0, id);
        });
        return list;
    }

    // Mueve una pill un lugar (dir = -1 antes, +1 después) dentro de su lado
    function moveBar(side, id, dir) {
        const list = barOrder(side);
        const i = list.indexOf(id);
        const j = i + dir;
        if (i < 0 || j < 0 || j >= list.length)
            return;
        list.splice(i, 1);
        list.splice(j, 0, id);
        data.bar[side] = list;
    }

    // Restablece una sección a los valores de fábrica (los de Config.qml o los iniciales de arriba).
    // `energy` = inactividad, avisos de batería y perfiles (lo mismo que reset()).
    function resetSection(name) {
        if (name === "energy") {
            reset();
            return;
        }
        batching = true;
        if (name === "theme") {
            data.theme.mode = "";
            data.theme.color = "#2979ff";
            data.theme.intensity = "vivid";
            data.theme.combos = {};
            data.theme.apps.kitty = false;
            data.theme.apps.gtk = false;
        } else if (name === "nightLight") {
            data.nightLight.mode = "sun";
            data.nightLight.temperature = App.Config.nightLight.temperature;
            data.nightLight.start = App.Config.nightLight.start;
            data.nightLight.end = App.Config.nightLight.end;
            data.nightLight.latitude = "";
            data.nightLight.longitude = "";
        } else if (name === "island") {
            data.island.left = "productivity";
            data.island.right = "control";
            data.island.middle = "none";
            data.island.wheel = "volume";
            data.island.shiftWheel = "brightness";
        } else if (name === "pillClicks") {
            data.wsPill.right = "workspaces";
            data.wsPill.middle = "none";
            data.wsPill.wheel = "workspace";
            data.windowPill.left = "windowApp";
            data.windowPill.right = "windowMenu";
            data.windowPill.middle = "closeWindow";
            data.notifPill.right = "dnd";
            data.notifPill.middle = "none";
        } else if (name === "barOrder") {
            data.bar.left = barDefaults.left.slice();
            data.bar.right = barDefaults.right.slice();
        } else if (name === "sounds") {
            data.sounds.enabled = true;
            data.sounds.volume = 0.8;
            data.sounds.events = ({});
            data.sounds.apps = ({});
        } else if (name === "pills") {
            for (const k of ["activeWindow", "zoom", "privacy", "tray", "network", "bluetooth", "battery", "notifications"])
                data.pills[k] = true;
        } else if (name === "clock") {
            data.clock.hour12 = true;
            data.clock.seconds = false;
            data.clock.dateFormat = "text";
        } else if (name === "notifications") {
            data.notifications.timeout = App.Config.notifications.popupTimeout / 1000;
            data.notifications.maxPopups = App.Config.notifications.maxPopups;
            data.notifications.dndSchedule.enabled = false;
            data.notifications.dndSchedule.from = "22:00";
            data.notifications.dndSchedule.to = "07:00";
            data.notifications.muted = [];
        } else if (name === "calendar") {
            data.calendar.timeZone = "";
            data.calendar.holidays = App.Config.calendar.holidays;
            data.calendar.refresh = 0;
        } else if (name === "tasks") {
            data.tasks.upcomingDays = App.Config.tasks.upcomingDays;
            data.tasks.summaryHour = App.Config.tasks.summaryHour;
            data.tasks.archiveDays = App.Config.tasks.archiveDays;
        } else if (name === "timer") {
            data.timer.presets = App.Config.timer.presets.slice();
            data.timer.pomodoro.work = App.Config.timer.pomodoro.work;
            data.timer.pomodoro.shortBreak = App.Config.timer.pomodoro.short;
            data.timer.pomodoro.longBreak = App.Config.timer.pomodoro.long;
            data.timer.pomodoro.every = App.Config.timer.pomodoro.every;
            data.timer.sound = "system";
        } else if (name === "workspaces") {
            data.workspaces.count = App.Config.workspaces.count;
            data.workspaces.style = "dots";
        } else if (name === "apps") {
            for (const k of ["terminal", "browser", "files", "terminalCmd", "browserCmd", "filesCmd"])
                data.apps[k] = "";
        } else if (name === "launcher") {
            data.launcher.maxResults = App.Config.launcher.maxResults;
            data.launcher.historyMax = App.Config.launcher.historyMax;
        } else if (name === "lock") {
            data.lock.blur = App.Config.lock.blur;
            data.lock.dim = App.Config.lock.dim;
            data.lock.notifications = true;
            data.lock.media = true;
        } else if (name === "appearance") {
            data.appearance.animations = true;
            data.appearance.wallpaperDir = "";
        }
        batching = false;
        file.selfWriteRestart();
        file.writeAdapter();
    }

    // ── Pasos de tiempo (segundos; 0 = Nunca, al final de la lista) ──
    function stepUp(sec) {
        if (sec <= 0)
            return 0;
        const next = App.Config.idle.steps.find(s => s > sec);
        return next === undefined ? 0 : next;
    }

    function stepDown(sec) {
        const steps = App.Config.idle.steps;
        if (sec <= 0)
            return steps[steps.length - 1];
        const prev = steps.filter(s => s < sec);
        return prev.length > 0 ? prev[prev.length - 1] : steps[0];
    }

    function format(sec) {
        if (sec <= 0)
            return "Nunca";
        if (sec < 60)
            return sec + " s";
        if (sec < 3600) {
            const m = sec / 60;
            return (Number.isInteger(m) ? m : m.toFixed(1).replace(".", ",")) + " min";
        }
        const h = Math.floor(sec / 3600);
        const m = Math.round((sec % 3600) / 60);
        return m === 0 ? h + " h" : h + " h " + m + " min";
    }

    // ── Porcentajes de los avisos de batería (pasos de 5, 0 = apagado) ──
    function pctUp(v) {
        return Math.min(50, Math.floor(v / 5) * 5 + 5);
    }

    function pctDown(v) {
        return Math.max(0, Math.ceil(v / 5) * 5 - 5);
    }

    function pctText(v) {
        return v <= 0 ? "Apagado" : v + " %";
    }

    // La carpeta debe existir antes de leer o escribir el archivo
    Process {
        running: true
        command: ["mkdir", "-p", store.dir]
        onExited: file.path = store.filePath
    }

    // Ventana tras guardar durante la cual se ignoran los cambios del archivo
    Timer {
        id: selfWrite
        interval: 500
    }

    FileView {
        id: file
        // path se asigna cuando la carpeta ya existe
        watchChanges: true
        printErrors: false
        adapter: store.data

        function selfWriteRestart() {
            selfWrite.restart();
        }

        // Las escrituras propias también disparan fileChanged; recargarlas pisaría cambios más
        // nuevos (p. ej. al restablecer, que cambia varios valores seguidos). Se ignoran.
        onFileChanged: {
            if (!selfWrite.running)
                reload();
        }
        onAdapterUpdated: {
            if (store.batching)
                return;
            selfWrite.restart();
            writeAdapter();
        }
        onSaved: selfWrite.restart()
        // Sin archivo: se crea con los valores por defecto
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
        }
    }
}
