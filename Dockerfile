FROM python:3.12-slim
COPY --chmod=644 probe.py /
USER 65534
CMD ["python","probe.py"]
