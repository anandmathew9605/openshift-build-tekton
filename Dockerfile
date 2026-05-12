# ── Docker build strategy uses this file ──────────────────────────────────────
# Base: Red Hat UBI9 Python 3.11 (same runtime as the S2I builder image)
FROM registry.access.redhat.com/ubi9/python-311:latest

# Labels help OpenShift and tooling identify the image
LABEL maintainer="anand" \
      app="hello-openshift" \
      version="1.0.0"

# Switch to root only for install steps, then drop back
USER root

# Copy dependency list first (layer cache: only reinstalls when deps change)
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application source
COPY app.py .

# Tell the container which user to run as (non-root, required by OpenShift)
USER 1001

# Environment variables baked into this image
ENV BUILD_STRATEGY="docker" \
    APP_VERSION="1.0.0" \
    PORT=8080

EXPOSE 8080

# Use gunicorn (production WSGI server) instead of Flask dev server
CMD ["gunicorn", "--bind", "0.0.0.0:8080", "--workers", "2", "app:app"]
