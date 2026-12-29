"""
app.py - Main Flask Web Application & REST Simulation Engine
Concept & Design by K.S.Chandra 2026
"""

import os
import sys
from flask import Flask, render_template, request, jsonify, Response

# Add current directory to path
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
if BASE_DIR not in sys.path:
    sys.path.insert(0, BASE_DIR)

from src.engine import ENGINE

app = Flask(
    __name__,
    template_folder=os.path.join(BASE_DIR, "templates"),
    static_folder=os.path.join(BASE_DIR, "static"),
)
app.config["SEND_FILE_MAX_AGE_DEFAULT"] = 0


@app.route("/")
def index():
    return render_template("index.html")


@app.route("/health")
def health():
    return jsonify({"status": "healthy", "engine": "Python 3.15", "version": "2.0.0"})


@app.route("/api/categories")
def api_categories():
    try:
        data = ENGINE.get_categories()
        return jsonify(data)
    except Exception as e:
        return jsonify({"error": str(e)}), 500


@app.route("/api/model/<name>")
def api_model_info(name):
    try:
        info = ENGINE.get_model_info(name)
        return jsonify(info)
    except Exception as e:
        return jsonify({"error": str(e)}), 404


@app.route("/api/simulate", methods=["POST"])
def api_simulate():
    try:
        body = request.get_json() or {}
        name = body.get("model_name", "Projectile Motion")
        params = body.get("parameters")
        plot_type = body.get("plot_type")
        dark_mode = body.get("dark_mode", True)

        result = ENGINE.run_simulation(
            name=name,
            params=params,
            plot_type=plot_type,
            dark_mode=dark_mode,
        )
        return jsonify(result)
    except Exception as e:
        return jsonify({"error": str(e)}), 400


@app.route("/api/export", methods=["POST"])
def api_export():
    try:
        body = request.get_json() or {}
        name = body.get("model_name", "Projectile Motion")
        params = body.get("parameters", {})
        fmt = body.get("format", "json").lower()

        if fmt == "csv":
            csv_content = ENGINE.export_csv(name, params)
            return Response(
                csv_content,
                mimetype="text/csv",
                headers={
                    "Content-Disposition": f"attachment; filename=physics_{name.lower().replace(' ', '_')}.csv"
                },
            )
        else:
            json_content = ENGINE.export_json(name, params)
            return Response(
                json_content,
                mimetype="application/json",
                headers={
                    "Content-Disposition": f"attachment; filename=physics_{name.lower().replace(' ', '_')}.json"
                },
            )
    except Exception as e:
        return jsonify({"error": str(e)}), 400


if __name__ == "__main__":
    port = int(os.environ.get("PORT", 8000))
    app.run(host="127.0.0.1", port=port, debug=False)
