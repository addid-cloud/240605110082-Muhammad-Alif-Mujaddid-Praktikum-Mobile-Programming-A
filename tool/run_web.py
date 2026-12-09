"""Run Chrome with the local tourism API proxy: python tool/run_web.py."""
import argparse
import shutil
import subprocess
import threading
from pathlib import Path

from web_server import ThreadingHTTPServer, WebHandler, is_running


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--api-port', type=int, default=8080)
    parser.add_argument('--web-port', type=int, default=5173)
    args = parser.parse_args()
    if not (1 <= args.api_port <= 65535 and 1 <= args.web_port <= 65535):
        parser.error('Port harus berada di antara 1–65535.')
    if args.api_port == args.web_port:
        parser.error('Port web dan API harus berbeda.')
    flutter = shutil.which('flutter')
    if flutter is None:
        parser.error('Flutter tidak ditemukan di PATH.')
    server = None
    if not is_running(args.api_port):
        try:
            server = ThreadingHTTPServer(('127.0.0.1', args.api_port), WebHandler)
        except OSError:
            parser.error(f'Port {args.api_port} sedang dipakai. Pilih --api-port lain.')
        threading.Thread(target=server.serve_forever, daemon=True).start()
    print(f'Proxy API aktif: http://127.0.0.1:{args.api_port}/api', flush=True)
    try:
        result = subprocess.call([
            flutter, 'run', '-d', 'chrome', f'--web-port={args.web_port}',
            f'--dart-define=TOURISM_API_BASE_URL=http://127.0.0.1:{args.api_port}/api',
        ], cwd=Path(__file__).resolve().parents[1])
        return result
    except KeyboardInterrupt:
        return 130
    finally:
        if server is not None:
            server.shutdown()
            server.server_close()


if __name__ == '__main__':
    raise SystemExit(main())
