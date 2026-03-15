import os
import time
import gzip
import hashlib
import logging
from enum import Enum
from typing import Optional
from fastapi import APIRouter
from pydantic import BaseModel, Field

router = APIRouter()

logger = logging.getLogger(__name__)


class ComputeTask(str, Enum):
    hash = "hash"
    compress = "compress"
    prime = "prime"
    matrix = "matrix"


class ComputeStressRequest(BaseModel):
    task: ComputeTask = Field(default=ComputeTask.hash, description="计算任务类型")
    iterations: int = Field(default=10000, ge=1, le=1000000, description="迭代次数")


class ComputeStressResponse(BaseModel):
    task: str
    iterations: int
    elapsed_ms: float
    ops_per_second: float


def hash_task(iterations: int) -> None:
    """SHA256 哈希计算"""
    data = b"stress_test_payload_" * 64  # 1KB 数据
    for _ in range(iterations):
        hashlib.sha256(data).digest()


def compress_task(iterations: int) -> None:
    """gzip 压缩"""
    data = os.urandom(10240)  # 10KB 随机数据
    for _ in range(iterations):
        gzip.compress(data, compresslevel=6)


def prime_task(iterations: int) -> None:
    """质数计算"""
    def is_prime(n: int) -> bool:
        if n < 2:
            return False
        if n == 2:
            return True
        if n % 2 == 0:
            return False
        for i in range(3, int(n ** 0.5) + 1, 2):
            if n % i == 0:
                return False
        return True
    
    count = 0
    n = 2
    while count < iterations:
        if is_prime(n):
            count += 1
        n += 1


def matrix_task(iterations: int) -> None:
    """矩阵乘法 (使用 numpy)"""
    try:
        import numpy as np
        for _ in range(iterations):
            a = np.random.rand(200, 200)
            b = np.random.rand(200, 200)
            np.dot(a, b)
    except ImportError:
        # numpy 不可用时使用纯 Python
        for _ in range(iterations):
            size = 50
            a = [[i * j for j in range(size)] for i in range(size)]
            b = [[i + j for j in range(size)] for i in range(size)]
            [[sum(a[i][k] * b[k][j] for k in range(size)) for j in range(size)] for i in range(size)]


TASK_HANDLERS = {
    ComputeTask.hash: hash_task,
    ComputeTask.compress: compress_task,
    ComputeTask.prime: prime_task,
    ComputeTask.matrix: matrix_task,
}


@router.post("/compute", response_model=ComputeStressResponse)
async def compute_stress(request: ComputeStressRequest):
    """
    计算密集型压测接口
    
    任务类型:
    - hash: SHA256 哈希计算
    - compress: gzip 压缩
    - prime: 质数计算
    - matrix: 矩阵乘法
    """
    task = request.task
    iterations = request.iterations
    
    handler = TASK_HANDLERS[task]
    
    start_time = time.perf_counter()
    handler(iterations)
    end_time = time.perf_counter()
    
    elapsed_s = end_time - start_time
    elapsed_ms = elapsed_s * 1000
    ops_per_second = iterations / elapsed_s if elapsed_s > 0 else 0
    
    logger.info(f"Compute stress completed: task={task}, iterations={iterations}, elapsed_ms={elapsed_ms:.2f}")
    
    return ComputeStressResponse(
        task=task.value,
        iterations=iterations,
        elapsed_ms=round(elapsed_ms, 2),
        ops_per_second=round(ops_per_second, 2)
    )
