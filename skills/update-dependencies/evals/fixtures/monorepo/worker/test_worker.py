from worker import Job

def test_job():
    assert Job(id=1, url="https://example.com").id == 1
