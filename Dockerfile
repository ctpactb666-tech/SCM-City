FROM python:3.12-slim
WORKDIR /opt/scm-city
RUN pip install --no-cache-dir websockets==16.0
COPY server/city.py .
ENV DATA_DIR=/app/data PORT=3000
RUN mkdir -p /app/data
EXPOSE 3000
CMD ["python", "/opt/scm-city/city.py"]
