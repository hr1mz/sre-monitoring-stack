FROM python:3.12-slim
COPY probe.py /
USER 65534
CMD ["python","probe.py"]
