import os
import logging
from fastapi import APIRouter, Query
from fastapi.responses import Response

router = APIRouter()

logger = logging.getLogger(__name__)

# 预生成的 payload 缓存 (最大 100MB)
PAYLOAD_CACHE: dict[int, bytes] = {}
MAX_CACHE_SIZE = 100 * 1024 * 1024  # 100MB

# 预生成常用大小的 payload
PREGENERATED_SIZES = [1024, 10240, 102400, 1048576, 10485760]  # 1KB, 10KB, 100KB, 1MB, 10MB


def get_payload(size: int) -> bytes:
    """获取指定大小的 payload，使用缓存"""
    if size in PAYLOAD_CACHE:
        return PAYLOAD_CACHE[size]
    
    if size <= MAX_CACHE_SIZE:
        # 生成重复 pattern，比 random 更快
        pattern = b"X" * min(size, 8192)
        payload = (pattern * (size // len(pattern) + 1))[:size]
        PAYLOAD_CACHE[size] = payload
        return payload
    else:
        # 超大 payload 不缓存，直接生成
        pattern = b"X" * 8192
        return (pattern * (size // len(pattern) + 1))[:size]


# 启动时预生成常用 payload
for s in PREGENERATED_SIZES:
    get_payload(s)


@router.get("/network")
async def network_stress(
    size: int = Query(default=1048576, ge=1, le=104857600, description="响应大小 (bytes), 1B - 100MB")
):
    """
    网络密集型压测接口
    
    - 高带宽场景: size=10485760 (10MB)
    - 高 PPS 场景: size=1024 (1KB)
    """
    payload = get_payload(size)
    
    logger.info(f"Network stress: size={size}")
    
    return Response(
        content=payload,
        media_type="application/octet-stream",
        headers={
            "Content-Length": str(size),
            "X-Payload-Size": str(size)
        }
    )
