import QtQuick

// Carga runik-swe-plugin y deja el objeto listo en la propiedad "swe".
// Se copia a cada app que necesite cálculos astronómicos o astrológicos:
//
//     CargadorSwe {
//         id: cargador
//         onListo: { ... cargador.swe.getBodiePosJson(...) ... }
//         onFallo: function (error) { ... }
//     }
//     Component.onCompleted: cargador.cargar()
//
// Si el plugin no está en el teléfono, lo descarga. Si no se puede y la APK de Runik es
// de las que traían Swiss Ephemeris adentro (hasta la v1.12.29.1), usa esa.
Item {
    id: r
    visible: false
    readonly property string nombre: "runik-swe-plugin"
    property var swe: null
    property bool deLaApk: false       // verdadero si no se pudo usar el plugin y es la de la APK
    property bool descargando: false
    property string texto: ""          // qué está haciendo, o el error, para mostrar

    signal listo()
    signal fallo(string error)

    function cargar() {
        if (descargando) return
        if (swe) { listo(); return }
        if (typeof plugins === "undefined") {
            sinPlugin("Esta versión de Runik no carga plugins. Hay que instalar la última APK de Runik.")
            return
        }
        if (plugins.cargar(nombre)) { crear(); return }
        texto = "Descargando Swiss Ephemeris…"
        descargando = true
        plugins.instalar(nombre)       // sigue en onInstalado
    }
    function crear() {
        try { swe = Qt.createQmlObject("import runik.Swe; Swe { }", r, "swe") }
        catch (e) { sinPlugin("No se pudo crear Swe: " + e); return }
        texto = ""
        listo()
    }
    function sinPlugin(error) {
        try { swe = Qt.createQmlObject("import swe 1.0; Swe { }", r, "sweApk") }
        catch (e) { texto = error; fallo(error); return }
        swe.setSwePath("auto")
        deLaApk = true
        texto = ""
        listo()
    }

    Connections {
        target: typeof plugins !== "undefined" ? plugins : null
        function onInstalado(nombre, ok, error) {
            if (nombre !== r.nombre || !r.descargando) return
            r.descargando = false
            if (ok) r.crear(); else r.sinPlugin(error)
        }
        function onProgreso(nombre, recibido, total) {
            if (nombre === r.nombre && r.descargando)
                r.texto = "Descargando Swiss Ephemeris: " + (recibido / 1048576).toFixed(1) + " MB"
        }
    }
}
