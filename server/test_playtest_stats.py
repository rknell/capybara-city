import http.client
import json
import sqlite3
import tempfile
import threading
import unittest
from pathlib import Path

from playtest_stats import INSERT, LIMITS, PATH, UsageServer, database, report, today


def sample(day, batch_id="1" * 32, version="1.2.3", **metrics):
    return {
        **dict.fromkeys(LIMITS, 0), "id": batch_id, "install_id": "d" * 32,
        "version": version, "day": day, **metrics,
    }


class PlaytestStatsTest(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.db_path = Path(self.directory.name) / "playtest.sqlite"
        self.server = UsageServer(("127.0.0.1", 0), self.db_path)
        self.thread = threading.Thread(target=self.server.serve_forever)
        self.thread.start()

    def tearDown(self):
        self.server.shutdown()
        self.thread.join()
        self.server.server_close()
        self.directory.cleanup()

    def request(self, method, path, body=None):
        with_connection = http.client.HTTPConnection(*self.server.server_address, timeout=5)
        try:
            with_connection.request(method, path, body, {"Content-Type": "application/json"})
            return with_connection.getresponse().status
        finally:
            with_connection.close()

    def test_intake_validates_and_handles_out_of_order_retries(self):
        day = today()
        initial = sample(day, launches=1)
        later = {**initial, "sessions": 1, "active_ms": 90_000, "capybaras_created": 2}
        for data, expected in [
            (initial, 204), (later, 204), (initial, 204),
            ({**initial, "install_id": "e" * 32}, 409),
            ({**initial, "city_name": "Willow Lane"}, 400),
            ({**initial, "launches": True}, 400),
            ({**initial, "day": day - 90}, 400),
        ]:
            self.assertEqual(self.request("POST", PATH, json.dumps(data)), expected)
        self.assertEqual(self.request("GET", PATH), 404)
        self.assertEqual(self.request("POST", PATH, "x" * 1025), 413)
        with database(self.db_path) as connection:
            self.assertEqual(connection.execute(
                "SELECT launches, sessions, active_ms, capybaras_created FROM usage"
            ).fetchall(), [(1, 1, 90000, 2)])

    def test_retention_includes_returns_on_newer_versions_and_excludes_title_only(self):
        day = today()
        with database(self.db_path) as connection:
            connection.executemany(INSERT, [
                sample(day-11, "1" * 32, launches=1),
                sample(day-10, "2" * 32, launches=1, sessions=1, active_ms=60_000),
                sample(day-9, "3" * 32, "1.2.4", launches=1, sessions=1, active_ms=20_000),
                sample(day-3, "4" * 32, "1.2.4", sessions=1, active_ms=100_000, cities_created=1),
                sample(day-2, "5" * 32, "1.2.4", launches=1),
                sample(day-90, "6" * 32, "0.0.1", launches=1),
            ])
            connection.row_factory = sqlite3.Row
            devices = {row["version"]: row for row in report(connection, "devices", day)}
            self.assertEqual(devices["all"]["first_launch_day"], day - 11)
            self.assertEqual(devices["all"]["first_play_day"], day - 10)
            self.assertEqual(devices["all"]["last_play_day"], day - 3)
            self.assertEqual(devices["all"]["play_span_days"], 8)
            self.assertEqual(devices["all"]["active_days"], 3)
            self.assertEqual(devices["all"]["days_since_play"], 3)
            self.assertEqual(devices["all"]["active_minutes"], 3)
            versions = {row["version"]: row for row in report(connection, "versions", day)}
            self.assertEqual(versions["1.2.3"]["day_1_returned"], 1)
            self.assertEqual(versions["1.2.3"]["day_7_returned"], 1)
            self.assertNotIn("0.0.1", versions)
