# Minimal serving image for the chess-agent move-prediction API, built to
# run as a Hugging Face Docker Space (CPU only, no GPU on the free tier).
#
# Matches the Python version the original chess_agent repo's venv is tested
# against (3.12).
FROM python:3.12-slim

WORKDIR /app

# System build deps needed to compile any wheels pip can't find prebuilt
# (kept minimal; removed from the final layer isn't possible with a single
# RUN here without multi-stage, but slim + --no-cache-dir keeps this small).
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt /app/requirements.txt

# Install the CPU-only torch wheel from PyTorch's own CPU package index
# first -- NOT the main repo's torch==2.14.0+cu130 CUDA pin, which would
# pull in multi-GB CUDA runtime libraries this CPU-only Space never uses.
RUN pip install --no-cache-dir torch==2.14.0 --index-url https://download.pytorch.org/whl/cpu

# Everything else from the regular PyPI index.
RUN pip install --no-cache-dir -r /app/requirements.txt

COPY src/ /app/src/
COPY checkpoints/ /app/checkpoints/

ENV PYTHONPATH=/app/src
# Default port matches Hugging Face Docker Spaces' expectation (7860).
# Render (and most other PaaS hosts) instead inject their own $PORT at
# runtime and require the app to bind to it -- the shell form below
# expands $PORT if the host sets it, falling back to 7860 otherwise, so
# the same image works unmodified on either platform.
ENV PORT=7860
EXPOSE 7860

CMD ["sh", "-c", "uvicorn chess_agent.api.main:app --host 0.0.0.0 --port ${PORT}"]
