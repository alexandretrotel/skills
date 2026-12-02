import httpx
from pydantic import BaseModel

class Job(BaseModel):
    id: int
    url: str

def fetch(job: Job) -> int:
    return httpx.get(job.url, timeout=10).status_code
