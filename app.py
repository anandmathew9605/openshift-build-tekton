from flask import Flask, jsonify
import os
import socket
import datetime

app = Flask(__name__)

BUILD_STRATEGY = os.environ.get("BUILD_STRATEGY", "unknown")
APP_VERSION    = os.environ.get("APP_VERSION", "1.0.0")

@app.route("/")
def hello():
    return jsonify({
        "message":        "Hello from OpenShift!",
        "build_strategy": BUILD_STRATEGY,
        "version":        APP_VERSION,
        "hostname":       socket.gethostname(),
        "timestamp":      datetime.datetime.utcnow().isoformat() + "Z",
    })

@app.route("/health")
def health():
    return jsonify({"status": "ok"}), 200

if __name__ == "__main__":
    port = int(os.environ.get("PORT", 8080))
    app.run(host="0.0.0.0", port=port)
