import asyncio
import json
import unittest

import websockets
from relay import Relay


class RelayTest(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.relay = Relay(playtest=True)
        self.server = await websockets.serve(self.relay.serve, "127.0.0.1", 0)
        self.url = "ws://127.0.0.1:" + str(self.server.sockets[0].getsockname()[1])
        self.peers = []

    async def asyncTearDown(self):
        for peer in self.peers:
            await peer.close()
        self.server.close()
        await self.server.wait_closed()

    async def open(self, op, **fields):
        ws = await websockets.connect(self.url)
        self.peers.append(ws)
        await ws.send(json.dumps({"version": 1, "op": op, **fields}))
        return ws, json.loads(await asyncio.wait_for(ws.recv(), 3))

    async def test_entitlement_invite_and_reconnect(self):
        _, bad = await self.open("host", proof={"store": "guest"})
        self.assertEqual(bad["op"], "error")
        host, created = await self.open("host", proof={"store": "playtest"})
        guest, waiting = await self.open("join", code=created["code"])
        self.assertEqual(waiting["op"], "waiting")
        self.assertEqual(json.loads(await host.recv())["op"], "request")
        await host.send(json.dumps({"op": "accept"}))
        accepted = json.loads(await guest.recv())
        self.assertEqual(accepted["op"], "accepted")
        self.assertEqual(json.loads(await host.recv())["op"], "peer_joined")
        _, third = await self.open("join", code=created["code"])
        self.assertEqual(third["op"], "error")
        await guest.send(b"actor-take")
        self.assertEqual(await host.recv(), b"actor-take")
        await guest.close()
        self.assertEqual(json.loads(await host.recv())["op"], "peer_away")
        _, wrong = await self.open("resume", code=created["code"], role="guest", token="wrong")
        self.assertEqual(wrong["op"], "error")
        again, ok = await self.open("resume", code=created["code"], role="guest", token=accepted["token"])
        self.assertEqual(ok["op"], "resumed")
        self.assertEqual(json.loads(await host.recv())["op"], "peer_back")
        await host.send(b"checkpoint")
        self.assertEqual(await again.recv(), b"checkpoint")
        await host.send(json.dumps({"op": "leave"}))
        self.assertEqual(json.loads(await again.recv())["op"], "ended")

    async def test_production_rejects_playtest_host(self):
        self.relay.playtest = False
        _, response = await self.open("host", proof={"store": "playtest"})
        self.assertEqual(response["op"], "error")


if __name__ == "__main__":
    unittest.main()
