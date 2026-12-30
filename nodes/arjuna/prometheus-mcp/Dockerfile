FROM python:3-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY prometheus_mcp.py .

CMD ["python", "prometheus_mcp.py"]
