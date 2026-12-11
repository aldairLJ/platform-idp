import os

from fastapi import FastAPI
from prometheus_fastapi_instrumentator import Instrumentator

app = FastAPI(title="Sample IDP Service", version="1.0.0")
Instrumentator().instrument(app).expose(app, endpoint="/metrics")


@app.get("/")
def read_root():
    return {
        "service": "sample-api",
        "version": os.getenv("APP_VERSION", "dev"),
        "status": "running",
    }


@app.get("/health")
def health_check():
    return {"status": "ok"}
