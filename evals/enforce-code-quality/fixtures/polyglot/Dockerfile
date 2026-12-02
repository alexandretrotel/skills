FROM python:latest
RUN apt-get update && apt-get install -y curl
COPY . /app
RUN pip install httpx pyyaml
CMD python /app/app/main.py /app/config.yaml
