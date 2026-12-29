"""
launch.py - Cross-Platform Application Launcher for Physics Modelling Lab
Concept & Design by K.S.Chandra 2026
"""

import argparse
import os
import socket
import sys
import time
import webbrowser
import subprocess


def is_port_free(port: int, host: str = "127.0.0.1") -> bool:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.settimeout(0.5)
        return s.connect_ex((host, port)) != 0


def find_free_port(preferred: int = 8000, host: str = "127.0.0.1") -> int:
    if is_port_free(preferred, host):
        return preferred
    for p in range(preferred + 1, preferred + 100):
        if is_port_free(p, host):
            return p
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("", 0))
        return s.getsockname()[1]


def open_browser_delayed(url: str, delay: float = 1.0):
    import threading

    def _open():
        time.sleep(delay)
        print(f"Opening browser at: {url}")
        webbrowser.open(url)

    t = threading.Thread(target=_open, daemon=True)
    t.start()


def main():
    parser = argparse.ArgumentParser(
        description="Launch Physics Modelling Lab Application (Concept & Design by K.S.Chandra 2026)"
    )
    parser.add_argument("--port", type=int, default=8000, help="Port to listen on (default 8000)")
    parser.add_argument("--host", type=str, default="127.0.0.1", help="Host interface (default 127.0.0.1)")
    parser.add_argument("--no-browser", action="store_true", help="Do not open browser automatically")
    parser.add_argument("--streamlit", action="store_true", help="Launch the alternative Streamlit UI")
    args = parser.parse_args()

    project_dir = os.path.dirname(os.path.abspath(__file__))
    os.chdir(project_dir)

    print("=" * 60)
    print("   PHYSICS MODELLING LAB")
    print("   Concept & Design by K.S.Chandra 2026")
    print("   Contact: kavikondalaschandra@gmail.com")
    print("=" * 60)
    print("Engine: Python 3.15 + NumPy + SciPy + Plotly (High Speed, Zero Lag)")

    if args.streamlit:
        print("\nStarting Streamlit interface...")
        port = find_free_port(8501, args.host)
        cmd = [
            sys.executable,
            "-m",
            "streamlit",
            "run",
            os.path.join(project_dir, "streamlit_app.py"),
            f"--server.port={port}",
            f"--server.address={args.host}",
        ]
        if not args.no_browser:
            cmd.append("--server.headless=false")
        else:
            cmd.append("--server.headless=true")
        try:
            subprocess.run(cmd)
        except KeyboardInterrupt:
            print("\nShutting down Streamlit...")
        return

    port = find_free_port(args.port, args.host)
    url = f"http://{args.host}:{port}"
    print(f"\nServer running at: {url}")
    print("Press Ctrl+C to terminate the application.\n")

    if not args.no_browser:
        open_browser_delayed(url, delay=0.8)

    # Import Flask app and run
    from app import app

    try:
        app.run(host=args.host, port=port, debug=False)
    except KeyboardInterrupt:
        print("\nPhysics Modelling Lab terminated gracefully.")


if __name__ == "__main__":
    main()
