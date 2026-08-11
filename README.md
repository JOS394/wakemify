# Wakemify ☀️

**Wakemify** es una aplicación nativa, ultra-ligera y rápida para mantener encendida la pantalla de tu Mac. Reescrita al 100% en **Swift 6** y **SwiftUI** para macOS, ofreciendo el máximo rendimiento con un consumo mínimo de recursos.

---

## 🚀 Características Principal

- ⚡️ **Prevención de sueño nativa**: Control de energía mediante la API `IOKit` de macOS (`IOPMAssertion`).
- 🌙 **Barra de menú nativa**: Indicador dinámico en el System Tray (Sol ☀️ cuando está activo, Luna 🌙 cuando está inactivo).
- 🎨 **Soporte automático para Modo Oscuro y Claro**: Se adapta en tiempo real a las preferencias visuales de macOS usando tokens semánticos de sistema.
- ⏱️ **Temporizadores inteligentes**: Modos predefinidos (Indefinido, 30 min, 1 hora, 2 horas y 5 horas) con cuenta regresiva en tiempo real `MM:SS`.
- 🚀 **Inicio con el sistema**: Integración nativa con `SMAppService` de macOS Ventura, Sonoma y Sequoia.
- 💡 **Carga perezosa (Lazy Popover Loading)**: Destruye las vistas de la memoria al cerrar el menú, manteniendo la RAM en niveles mínimos.

---

## 📊 Métricas de Rendimiento (Comparativa v1 vs v2)

| Métrica | v1.0 (Go + Wails + Svelte) | **v2.0 Nativa (Swift 6 + SwiftUI)** | Mejora |
| :--- | :--- | :--- | :--- |
| **Memoria RAM Heap en Reposo** | ~90 MB - 120 MB | **3.7 MB** 🔥 | **~96% menos memoria** |
| **Tamaño de la Aplicación (`.app`)** | ~10 MB - 15 MB | **336 KB** | **97.7% más ligera** |
| **Paquete Instalable (`.zip`)** | ~5 MB - 8 MB | **80 KB** | **98.8% más compacto** |
| **Uso de CPU en Reposo** | Motor WebKit activo | **0.0%** | **Cero impacto en batería** |
| **Tiempo de Compilación** | ~15 - 30s | **0.10s** | **Ultra-rápido** |
| **Dependencias Externas** | Go + Node.js + Wails | **0 Dependencias** | **100% Nativo de macOS** |

---

## 🛠️ Stack Tecnológico

* **Lenguaje**: Swift 6
* **Interfaz de Usuario**: SwiftUI + AppKit (`NSStatusItem` & `NSPopover`)
* **Gestión de Energía**: `IOKit/pwr_mgt` (`IOPMAssertionCreateWithName`, `IOPMAssertionRelease`)
* **Auto-inicio**: `ServiceManagement` (`SMAppService.mainApp`)
* **Iconografía**: Apple SF Symbols 5 (`sun.max.fill`, `moon.fill`, `clock`, `power`, `info.circle`)

---

## 🖥️ Requisitos del Sistema

* **Sistema Operativo**: macOS 13.0 (Ventura), macOS 14.0 (Sonoma), macOS 15.0 (Sequoia) o superior.
* **Arquitectura**: Apple Silicon (M1/M2/M3/M4) o procesadores Intel.
* **Requisitos de Compilación**: Xcode 15.0+ / Swift 6.0+.

---

## 📦 Compilación y Desarrollo

Todo el código fuente ejecutable se encuentra en el directorio `macOS/`.

### 1. Compilar y Ejecutar en Modo Debug

```bash
cd macOS
swift build
./.build/debug/Wakemify
```

### 2. Empaquetar la Aplicación (`Wakemify.app`)

```bash
cd macOS
./build_app.sh
```

El ejecutable firmado se generará en `macOS/build/Wakemify.app` (Tamaño: **336 KB**).

### 3. Generar Paquete Instalable de Producción (`.zip`)

```bash
cd macOS
./create_release.sh
```

Genera el paquete listo para distribución en `macOS/release/Wakemify-v2.0.0-macOS.zip` (Tamaño: **80 KB**).

---

## 📁 Estructura del Proyecto

```text
wakemify/
├── README.md                          # Documentación oficial del proyecto
├── .gitignore                         # Exclusiones de Git
└── macOS/                             # Proyecto Swift 6 Nativo
    ├── Package.swift                  # Manifiesto de Swift Package Manager
    ├── build_app.sh                   # Script de packaging (.app)
    ├── create_release.sh              # Script de firmas y generación de release (.zip)
    ├── Resources/
    │   └── Info.plist                 # Configuración de agente de menubar (LSUIElement)
    └── Sources/Wakemify/
        ├── PowerManager.swift         # Gestión de IOPMAssertion e IOKit
        ├── LaunchAtLoginManager.swift # Gestión de inicio con el sistema (SMAppService)
        ├── AppState.swift             # Coordinador de estado reactivo
        ├── Theme.swift                # Tokens de diseño y colores semánticos estáticos
        ├── MainMenuView.swift         # Vista principal de menú y temporizadores
        ├── AboutView.swift            # Vista de información, contacto y donaciones
        ├── ContentView.swift          # Contenedor de navegación entre vistas
        ├── StatusBarController.swift  # Controlador AppKit con Carga Perezosa (Lazy Popover)
        └── WakemifyApp.swift          # Punto de entrada de la aplicación (@main)
```

---

## 📖 Modo de Uso

1. Al iniciar la aplicación, Wakemify aparecerá en tu barra de menú con el icono de Luna 🌙.
2. Haz clic en el icono para desplegar el menú emergente.
3. Elige entre **Activar (Indefinido)** o un temporizador predefinido (**30m**, **1h**, **2h** o **5h**).
4. El icono cambiará a Sol ☀️ indicando que la pantalla de tu Mac no entrará en reposo.
5. Puedes hacer clic en **Desactivar** en cualquier momento para restaurar el comportamiento normal del sistema.
6. En **About Wakemify**, puedes activar la casilla **Iniciar con el sistema** para que la app se ejecute al encender tu Mac.

---

## ☕️ Donaciones y Contacto

- **Correo electrónico**: joseespana94@gmail.com
- **PayPal / Invítame un café**: [https://paypal.me/JOS32994](https://paypal.me/JOS32994)

---

## 📄 Licencia

Este proyecto está bajo la Licencia **GNU General Public License v3.0 (GNU GPLv3)**.
