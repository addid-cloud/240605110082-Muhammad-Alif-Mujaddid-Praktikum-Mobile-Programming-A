"""Local Flutter Web server with a fixed, same-origin tourism API proxy.

Usage: flutter build web && python tool/web_server.py
Development: flutter run -d chrome --dart-define=TOURISM_API_BASE_URL=http://127.0.0.1:8080/api
(run this server in a second terminal).
Only binds to loopback. Not a production server or arbitrary URL proxy.
"""
import argparse
import json
import urllib.error
import urllib.parse
import urllib.request
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

UPSTREAM = 'https://public-api-wisata.vercel.app'
ROOT = Path(__file__).resolve().parents[1] / 'build' / 'web'
ENDPOINTS = {'/api/provinsi', '/api/wisata', '/api/detail'}


class WebHandler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(ROOT), **kwargs)

    def end_headers(self):
        # Flutter's development web port varies; allow only loopback origins.
        origin = self.headers.get('Origin', '')
        parsed = urllib.parse.urlsplit(origin)
        if parsed.scheme == 'http' and parsed.hostname in {'localhost', '127.0.0.1', '[::1]', '::1'}:
            self.send_header('Access-Control-Allow-Origin', origin)
            self.send_header('Vary', 'Origin')
        super().end_headers()

    def do_GET(self):
        parsed = urllib.parse.urlsplit(self.path)
        if parsed.path == '/health':
            self._json_response(200, {'service': 'jelajah-tourism-proxy'})
            return
        if parsed.path.startswith('/api/'):
            if parsed.path not in ENDPOINTS:
                self.send_error(404, 'Unknown API endpoint')
                return
            url = UPSTREAM + parsed.path
            if parsed.query:
                url += '?' + parsed.query
            try:
                with urllib.request.urlopen(url, timeout=20) as response:
                    body = response.read()
                    status = response.status
                    content_type = response.headers.get('Content-Type', 'application/json')
            except urllib.error.HTTPError as error:
                body, status = error.read(), error.code
                content_type = 'application/json'
            except (OSError, urllib.error.URLError):
                self._json_response(502, {
                    'status': 502,
                    'message': 'Layanan wisata sementara tidak dapat dijangkau. Silakan coba lagi.',
                })
                return
            self.send_response(status)
            self.send_header('Content-Type', content_type)
            self.send_header('Content-Length', str(len(body)))
            self.send_header('Cache-Control', 'no-store')
            self.end_headers()
            self.wfile.write(body)
            return
        super().do_GET()

    def _json_response(self, status, payload):
        body = json.dumps(payload, ensure_ascii=False).encode('utf-8')
        self.send_response(status)
        self.send_header('Content-Type', 'application/json; charset=utf-8')
        self.send_header('Content-Length', str(len(body)))
        self.send_header('Cache-Control', 'no-store')
        self.end_headers()
        self.wfile.write(body)

    def do_OPTIONS(self):
        if urllib.parse.urlsplit(self.path).path not in ENDPOINTS:
            self.send_error(404, 'Unknown API endpoint')
            return
        self.send_response(204)
        self.send_header('Access-Control-Allow-Methods', 'GET, OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Accept, Content-Type')
        self.send_header('Content-Length', '0')
        self.end_headers()


def is_running(port):
    try:
        with urllib.request.urlopen(f'http://127.0.0.1:{port}/health', timeout=2) as response:
            return json.load(response).get('service') == 'jelajah-tourism-proxy'
    except (OSError, ValueError, AttributeError):
        return False


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--port', type=int, default=8080)
    parser.add_argument('--reuse-running', action='store_true')
    args = parser.parse_args()
    if args.reuse_running and is_running(args.port):
        print(f'Jelajah Indonesia: http://127.0.0.1:{args.port} (proxy sudah aktif)', flush=True)
        return
    server = ThreadingHTTPServer(('127.0.0.1', args.port), WebHandler)
    print(f'Jelajah Indonesia: http://127.0.0.1:{args.port}', flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == '__main__':
    main()
