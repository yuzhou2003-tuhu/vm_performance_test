import logging
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.routers import health, io_stress, network_stress, compute_stress

logging.basicConfig(
    level=logging.INFO,
    format='{"timestamp":"%(asctime)s","level":"%(levelname)s","message":"%(message)s"}',
    datefmt='%Y-%m-%dT%H:%M:%SZ'
)

app = FastAPI(
    title="Stress Test Server",
    description="云环境性能测试服务",
    version="1.0.0"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(health.router, prefix="/api", tags=["health"])
app.include_router(io_stress.router, prefix="/api/stress", tags=["io"])
app.include_router(network_stress.router, prefix="/api/stress", tags=["network"])
app.include_router(compute_stress.router, prefix="/api/stress", tags=["compute"])


@app.on_event("startup")
async def startup_event():
    logging.info("Stress test server started")


@app.on_event("shutdown")
async def shutdown_event():
    logging.info("Stress test server stopped")
