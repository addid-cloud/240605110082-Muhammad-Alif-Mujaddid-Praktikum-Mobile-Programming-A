import importlib.util
import pathlib
import threading
import unittest
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


class ProxyTests(unittest.TestCase):
    def setUp(self):
        spec = importlib.util.spec_from_file_location('web_server', pathlib.Path(__file__).with_name('web_server.py'))
        self.module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(self.module)
        self.server = ThreadingHTTPServer(('127.0.0.1', 0), self.module.WebHandler)
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        self.base = f'http://127.0.0.1:{self.server.server_port}'

    def tearDown(self):
        self.server.shutdown()
        self.server.server_close()

    def test_health_identifies_running_proxy(self):
        self.assertTrue(self.module.is_running(self.server.server_port))

    def test_preflight_accepts_loopback_origin(self):
        origin = 'http://localhost:5173'
        request = urllib.request.Request(self.base + '/api/provinsi',
            method='OPTIONS', headers={'Origin': origin})
        with urllib.request.urlopen(request) as response:
            self.assertEqual(response.status, 204)
            self.assertEqual(response.headers['Access-Control-Allow-Origin'], origin)
            self.assertIn('GET', response.headers['Access-Control-Allow-Methods'])

    def test_untrusted_origins_are_not_allowed(self):
        request = urllib.request.Request(self.base + '/api/provinsi',
            method='OPTIONS', headers={'Origin': 'https://untrusted.example'})
        with urllib.request.urlopen(request) as response:
            self.assertIsNone(response.headers.get('Access-Control-Allow-Origin'))

    def test_connection_failure_returns_json_and_cors(self):
        # Reserve a port and close it to obtain an unavailable upstream.
        temporary = ThreadingHTTPServer(('127.0.0.1', 0), self.module.WebHandler)
        port = temporary.server_port
        temporary.server_close()
        self.module.UPSTREAM = f'http://127.0.0.1:{port}'
        request = urllib.request.Request(self.base + '/api/provinsi',
            headers={'Origin': 'http://127.0.0.1:5173'})
        with self.assertRaises(urllib.error.HTTPError) as error:
            urllib.request.urlopen(request)
        self.assertEqual(error.exception.code, 502)
        self.assertEqual(error.exception.headers['Access-Control-Allow-Origin'], 'http://127.0.0.1:5173')
        self.assertIn(b'"status": 502', error.exception.read())

    def test_forwards_api_and_query_without_browser_cors(self):
        spec = importlib.util.spec_from_file_location('web_server', pathlib.Path(__file__).with_name('web_server.py'))
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        class Upstream(BaseHTTPRequestHandler):
            def do_GET(self):
                self.send_response(200)
                self.send_header('Content-Type', 'application/json')
                self.end_headers()
                self.wfile.write(self.path.encode())
        upstream = ThreadingHTTPServer(('127.0.0.1', 0), Upstream)
        module.UPSTREAM = f'http://127.0.0.1:{upstream.server_port}'
        server = ThreadingHTTPServer(('127.0.0.1', 0), module.WebHandler)
        for item in (upstream, server):
            threading.Thread(target=item.serve_forever, daemon=True).start()
        try:
            with urllib.request.urlopen(f'http://127.0.0.1:{server.server_port}/api/wisata?kodeProvinsi=2') as response:
                self.assertEqual(response.status, 200)
                self.assertEqual(response.read(), b'/api/wisata?kodeProvinsi=2')
            with self.assertRaises(urllib.error.HTTPError) as error:
                urllib.request.urlopen(f'http://127.0.0.1:{server.server_port}/api/arbitrary')
            self.assertEqual(error.exception.code, 404)
        finally:
            for item in (server, upstream):
                item.shutdown()
                item.server_close()


if __name__ == '__main__':
    unittest.main()
