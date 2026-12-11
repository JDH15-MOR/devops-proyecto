import signal
import threading
import time
from http.server import BaseHTTPRequestHandler, HTTPServer

app_running = True
PORT = 8000


def graceful_shutdown(signum, frame):
    global app_running

    print("\n⏹️ Señal de cierre recibida. Cerrando app limpiamente...")
    app_running = False


signal.signal(signal.SIGTERM, graceful_shutdown)
signal.signal(signal.SIGINT, graceful_shutdown)


class HealthHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            self.send_response(200)
            self.send_header("Content-Type", "text/plain")
            self.end_headers()
            self.wfile.write(b"ok")
        else:
            self.send_response(404)
            self.end_headers()

    def log_message(self, format, *args):
        pass  # evita ruido en los logs por cada probe


def start_health_server():
    server = HTTPServer(("0.0.0.0", PORT), HealthHandler)
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    return server


def saludo(nombre):
    return f"Buenas tardes, {nombre}!"


def despedida(nombre):
    return f"Adiós, {nombre}!"


if __name__ == "__main__":
    print("🚀 App iniciada. Presiona Ctrl+C para detener...")

    server = start_health_server()
    print(f"🩺 Health check escuchando en 0.0.0.0:{PORT}/health")

    print(saludo("DevOps"))
    print(saludo("Mundo"))
    print(despedida("DevOps"))

    print("\n📱 App en espera (escuchando señales)...")

    while app_running:
        time.sleep(1)

    server.shutdown()
    print("✅ App finalizada correctamente")
