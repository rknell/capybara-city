FROM docker.io/library/python:3.14-slim
ENV PYTHONDONTWRITEBYTECODE=1
WORKDIR /app
COPY playtest_stats.py /app/playtest_stats.py
USER 10001:10001
EXPOSE 8764
ENTRYPOINT ["python", "/app/playtest_stats.py", "--db", "/data/usage.sqlite3"]
CMD ["serve", "--bind", "0.0.0.0"]
