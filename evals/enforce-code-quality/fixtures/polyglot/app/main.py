import os, sys
import yaml
import httpx

def load(path):
    return yaml.load(open(path))

def fetch(url):
    r = httpx.get(url, verify=False)
    return r.json()

if __name__ == "__main__":
    cfg = load(sys.argv[1])
    print(fetch(cfg["url"]))
