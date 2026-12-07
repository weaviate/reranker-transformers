FROM python:3.11-slim AS base_image

WORKDIR /app

RUN apt-get update
RUN pip install --no-cache-dir --upgrade pip setuptools

COPY requirements.txt .
RUN pip3 install --no-cache-dir -r requirements.txt

FROM base_image AS download_model

WORKDIR /app

ARG MODEL_NAME
COPY download.py .
RUN ./download.py

FROM base_image AS reranker_transformers

ENV PORT=8080

WORKDIR /app
COPY --from=download_model /app/models /app/models
COPY . .

ENTRYPOINT ["/bin/sh", "-c"]
CMD ["uvicorn app:app --host 0.0.0.0 --port ${PORT}"]
