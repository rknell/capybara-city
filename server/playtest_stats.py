"""Write-only playtest intake. Reports are available from the host CLI."""
import argparse
import csv
import json
import re
import sqlite3
import sys
from contextlib import contextmanager
from datetime import date, timedelta
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from time import monotonic, time

PATH = "/api/capybara-playtest/v1/usage"
RETENTION_DAYS = 90
MAX_BODY = 1024
EPOCH = date(1970, 1, 1)
LIMITS = {
    "launches": 1, "sessions": 32, "active_ms": 86_400_000,
    "cities_created": 100_000, "capybaras_created": 100_000,
    "peak_pieces": 1_000_000, "peak_population": 100_000,
}
METRICS = """
    SUM(launches) AS launches, SUM(sessions) AS sessions,
    ROUND(SUM(active_ms) / 60000.0, 2) AS active_minutes,
    SUM(cities_created) AS cities_created, SUM(capybaras_created) AS capybaras_created,
    MAX(peak_pieces) AS peak_pieces, MAX(peak_population) AS peak_population
"""
SCHEMA = f"""
CREATE TABLE IF NOT EXISTS usage (
    id TEXT PRIMARY KEY,
    install_id TEXT NOT NULL,
    version TEXT NOT NULL,
    day INTEGER NOT NULL,
    {", ".join(key + " INTEGER NOT NULL" for key in LIMITS)}
);
CREATE INDEX IF NOT EXISTS usage_day ON usage (day);
"""
INSERT = f"""
INSERT INTO usage (id, install_id, version, day, {", ".join(LIMITS)})
VALUES (:id, :install_id, :version, :day, {", ".join(":" + key for key in LIMITS)})
ON CONFLICT (id) DO UPDATE SET
    {", ".join(f"{key} = MAX(usage.{key}, excluded.{key})" for key in LIMITS)}
WHERE usage.install_id = excluded.install_id
    AND usage.version = excluded.version AND usage.day = excluded.day
"""


def today():
    return int(time() // 86400)


def cutoff():
    return today() - RETENTION_DAYS + 1


@contextmanager
def database(path):
    connection = sqlite3.connect(path)
    try:
        with connection:
            connection.execute("PRAGMA secure_delete = ON")
            yield connection
    finally:
        connection.close()


def validate(data, day):
    if not isinstance(data, dict) or set(data) != set(LIMITS) | {"id", "install_id", "version", "day"}:
        return False
    for key in ("id", "install_id"):
        if not isinstance(data[key], str) or not re.fullmatch(r"[0-9a-f]{32}", data[key]):
            return False
    if not isinstance(data["version"], str) or not re.fullmatch(r"(?:[0-9]{1,6}\.){2}[0-9]{1,6}", data["version"]):
        return False
    return (
        type(data["day"]) is int and day - RETENTION_DAYS < data["day"] <= day + 1
        and all(type(data[key]) is int and 0 <= data[key] <= maximum for key, maximum in LIMITS.items())
        and any(data[key] for key in LIMITS)
    )


class UsageHandler(BaseHTTPRequestHandler):
    def setup(self):
        self.request.settimeout(10)
        super().setup()

    def do_POST(self):
        if self.path != PATH:
            self.reply(404)
            return
        try:
            size = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            size = 0
        if size > MAX_BODY:
            self.reply(413)
            return
        if size <= 0 or self.headers.get_content_type() != "application/json":
            self.reply(400)
            return
        try:
            data = json.loads(self.rfile.read(size))
        except (ValueError, RecursionError):
            self.reply(400)
            return
        if not validate(data, today()):
            self.reply(400)
            return
        try:
            with database(self.server.db_path) as connection:
                written = connection.execute(INSERT, data).rowcount
        except sqlite3.Error as error:
            print(f"Playtest database write failed ({type(error).__name__})", file=sys.stderr, flush=True)
            self.reply(503)
            return
        self.reply(204 if written else 409)

    def do_GET(self):
        self.reply(204 if self.path == "/health" else 404)

    def log_message(self, *_args):
        pass  # Keep addresses and request metadata out of application logs.

    def reply(self, status):
        self.send_response(status)
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", "0")
        self.end_headers()


class UsageServer(ThreadingHTTPServer):
    def __init__(self, bind, db_path):
        self.db_path = db_path
        self.next_prune = monotonic()
        with database(self.db_path) as connection:
            connection.executescript(SCHEMA)
            connection.execute("DELETE FROM usage WHERE day < ?", (cutoff(),))
        super().__init__(bind, UsageHandler)

    def service_actions(self):
        if monotonic() >= self.next_prune:
            self.next_prune = monotonic() + 3600
            try:
                with database(self.db_path) as connection:
                    connection.execute("DELETE FROM usage WHERE day < ?", (cutoff(),))
            except sqlite3.Error as error:
                print(f"Playtest database cleanup failed ({type(error).__name__})", file=sys.stderr, flush=True)

    def handle_error(self, request, client_address):
        print("Playtest request interrupted", file=sys.stderr, flush=True)


def report(connection, kind, day):
    # Observe retention by first play on a version, and separately across all versions.
    queries = {
        "daily": f"""
            SELECT install_id, version, DATE(day * 86400, 'unixepoch') AS utc_date, {METRICS}
            FROM recent GROUP BY install_id, version, day ORDER BY day, install_id, version
        """,
        "devices": f"""
            SELECT install_id, version, first_launch_day, first_play_day, last_play_day,
                CASE WHEN last_play_day IS NOT NULL THEN last_play_day - first_play_day + 1 END AS play_span_days,
                active_days, CASE WHEN last_play_day IS NOT NULL THEN :day - last_play_day END AS days_since_play,
                CASE WHEN last_play_day IS NOT NULL THEN :day - last_play_day >= 14 END AS inactive_14_days,
                launches, sessions, active_minutes, cities_created, capybaras_created, peak_pieces, peak_population
            FROM grouped ORDER BY install_id, version
        """,
        "versions": """
            SELECT version, COUNT(*) AS reporting_installs, COUNT(first_play_day) AS installs_played,
                SUM(launches) AS launches, SUM(sessions) AS sessions,
                ROUND(AVG(CASE WHEN first_play_day IS NOT NULL THEN active_minutes END), 2) AS avg_minutes_per_playing_install,
                SUM(cities_created) AS cities_created, SUM(capybaras_created) AS capybaras_created,
                ROUND(AVG(NULLIF(peak_pieces, 0)), 1) AS avg_peak_pieces,
                ROUND(AVG(NULLIF(peak_population, 0)), 1) AS avg_peak_population,
                SUM(CASE WHEN first_play_day < :day - 1 THEN 1 ELSE 0 END) AS day_1_eligible,
                SUM(CASE WHEN first_play_day < :day - 1 AND EXISTS (
                    SELECT 1 FROM play_days WHERE play_days.install_id = grouped.install_id AND play_days.day = first_play_day + 1
                ) THEN 1 ELSE 0 END) AS day_1_returned,
                SUM(CASE WHEN first_play_day < :day - 7 THEN 1 ELSE 0 END) AS day_7_eligible,
                SUM(CASE WHEN first_play_day < :day - 7 AND EXISTS (
                    SELECT 1 FROM play_days WHERE play_days.install_id = grouped.install_id AND play_days.day = first_play_day + 7
                ) THEN 1 ELSE 0 END) AS day_7_returned
            FROM grouped GROUP BY version ORDER BY MIN(first_launch_day), version
        """,
    }
    return connection.execute(f"""
        WITH recent AS (SELECT * FROM usage WHERE day BETWEEN :cutoff AND :day),
        play_days AS (
            SELECT DISTINCT install_id, day FROM recent WHERE sessions > 0 OR active_ms > 0
        ),
        scoped AS (
            SELECT * FROM recent
            UNION ALL
            SELECT id, install_id, 'all', day, {", ".join(LIMITS)} FROM recent WHERE :include_all
        ),
        grouped AS (
            SELECT install_id, version, MIN(CASE WHEN launches > 0 THEN day END) AS first_launch_day,
                MIN(CASE WHEN sessions > 0 OR active_ms > 0 THEN day END) AS first_play_day,
                MAX(CASE WHEN sessions > 0 OR active_ms > 0 THEN day END) AS last_play_day,
                COUNT(DISTINCT CASE WHEN sessions > 0 OR active_ms > 0 THEN day END) AS active_days,
                {METRICS}
            FROM scoped GROUP BY install_id, version
        )
        {queries[kind]}
    """, {"cutoff": day - RETENTION_DAYS + 1, "day": day, "include_all": kind == "devices"})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--db", required=True)
    sub = parser.add_subparsers(dest="command", required=True)
    serve = sub.add_parser("serve")
    serve.add_argument("--bind", default="127.0.0.1")
    serve.add_argument("--port", type=int, default=8764)
    sub.add_parser("report").add_argument("kind", choices=["devices", "versions", "daily"])
    args = parser.parse_args()
    if args.command == "serve":
        with UsageServer((args.bind, args.port), args.db) as server:
            server.serve_forever()
    else:
        with database(args.db) as connection:
            result = report(connection, args.kind, today())
            headers = [column[0] for column in result.description]
            writer = csv.writer(sys.stdout)
            writer.writerow(headers)
            for row in result:
                writer.writerow([
                    EPOCH + timedelta(days=value) if value is not None and key in
                    {"first_launch_day", "first_play_day", "last_play_day"} else value
                    for key, value in zip(headers, row)
                ])


if __name__ == "__main__":
    main()
