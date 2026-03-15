import os
import time
import random
import logging
from enum import Enum
from typing import Optional
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field

router = APIRouter()

logger = logging.getLogger(__name__)

TEST_FILE_PATH = os.environ.get("IO_TEST_FILE", "/data/testfile")
FILE_SIZE = 1024 * 1024 * 1024  # 1GB


class IOMode(str, Enum):
    randread = "randread"
    randwrite = "randwrite"
    seqread = "seqread"
    seqwrite = "seqwrite"


class IOStressRequest(BaseModel):
    block_size: int = Field(default=4096, ge=512, le=1048576, description="块大小 (bytes)")
    count: int = Field(default=1000, ge=1, le=100000, description="读写次数")
    mode: IOMode = Field(default=IOMode.randread, description="读写模式")


class IOStressResponse(BaseModel):
    mode: str
    block_size: int
    count: int
    iops: float
    throughput_mb: float
    latency_us: float
    elapsed_ms: float


def ensure_test_file():
    """确保测试文件存在"""
    if not os.path.exists(TEST_FILE_PATH):
        raise HTTPException(
            status_code=500,
            detail=f"Test file not found: {TEST_FILE_PATH}. Run 'dd if=/dev/zero of={TEST_FILE_PATH} bs=1M count=1024' to create it."
        )


def align_buffer(size: int) -> bytearray:
    """创建页对齐的缓冲区 (Direct I/O 要求)"""
    page_size = os.sysconf("SC_PAGESIZE")
    buf = bytearray(size + page_size)
    offset = (page_size - (id(buf) % page_size)) % page_size
    return memoryview(buf)[offset:offset + size]


@router.post("/io", response_model=IOStressResponse)
async def io_stress(request: IOStressRequest):
    ensure_test_file()
    
    block_size = request.block_size
    count = request.count
    mode = request.mode
    
    try:
        flags = os.O_RDWR
        if hasattr(os, 'O_DIRECT'):
            flags |= os.O_DIRECT
        
        fd = os.open(TEST_FILE_PATH, flags)
    except OSError as e:
        logger.error(f"Failed to open test file: {e}")
        raise HTTPException(status_code=500, detail=f"Failed to open test file: {e}")
    
    try:
        buf = align_buffer(block_size)
        max_offset = FILE_SIZE - block_size
        
        latencies = []
        start_time = time.perf_counter()
        
        for i in range(count):
            if mode in (IOMode.randread, IOMode.randwrite):
                offset = random.randint(0, max_offset // block_size) * block_size
            else:
                offset = (i * block_size) % max_offset
            
            op_start = time.perf_counter()
            os.lseek(fd, offset, os.SEEK_SET)
            
            if mode in (IOMode.randread, IOMode.seqread):
                os.read(fd, block_size)
            else:
                os.write(fd, buf)
            
            op_end = time.perf_counter()
            latencies.append((op_end - op_start) * 1_000_000)  # 转换为 μs
        
        end_time = time.perf_counter()
        elapsed_s = end_time - start_time
        elapsed_ms = elapsed_s * 1000
        
        iops = count / elapsed_s
        throughput_mb = (count * block_size) / (1024 * 1024) / elapsed_s
        avg_latency_us = sum(latencies) / len(latencies)
        
        logger.info(f"IO stress completed: mode={mode}, iops={iops:.2f}, throughput_mb={throughput_mb:.2f}")
        
        return IOStressResponse(
            mode=mode.value,
            block_size=block_size,
            count=count,
            iops=round(iops, 2),
            throughput_mb=round(throughput_mb, 2),
            latency_us=round(avg_latency_us, 2),
            elapsed_ms=round(elapsed_ms, 2)
        )
    
    finally:
        os.close(fd)
