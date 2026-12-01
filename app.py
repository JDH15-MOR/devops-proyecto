import signal
import time

app_running = True


def graceful_shutdown(signum, frame):
    global app_running

    print("\n⏹️ Señal de cierre recibida. Cerrando app limpiamente...")
    app_running = False


signal.signal(signal.SIGTERM, graceful_shutdown)
signal.signal(signal.SIGINT, graceful_shutdown)


def saludo(nombre):
    return f"Buenas tardes, {nombre}!"


def despedida(nombre):
    return f"Adiós, {nombre}!"


if __name__ == "__main__":
    print("🚀 App iniciada. Presiona Ctrl+C para detener...")

    print(saludo("DevOps"))
    print(saludo("Mundo"))
    print(despedida("DevOps"))

    print("\n📱 App en espera (escuchando señales)...")

    while app_running:
        time.sleep(1)

    print("✅ App finalizada correctamente")
