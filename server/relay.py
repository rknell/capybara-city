"""Private two-person rooms. Only session-control messages are interpreted here."""
import argparse
import asyncio
import json
import logging
import secrets
import ssl
import time
from dataclasses import dataclass, field

import websockets
from websockets.exceptions import ConnectionClosed

from entitlements import owns_full_game

ALPHABET = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
INVITE_SECONDS = 600
RECONNECT_SECONDS = 90
WIRE_VERSION = 1


async def notice(socket, op, **fields):
    if not socket or socket.closed:
        return
    try:
        await socket.send(json.dumps({"op": op, **fields}))
        if op in ("error", "ended"):
            # Godot discards unread frames when the closing handshake completes.
            # Let the application consume the terminal notice and close first.
            try:
                await asyncio.wait_for(socket.wait_closed(), timeout=3)
            except asyncio.TimeoutError:
                pass
    except ConnectionClosed:
        pass


@dataclass
class Room:
    code: str
    host: object
    guest: object = None
    pending: object = None
    admitted: bool = False
    expires: float = field(default_factory=lambda: time.monotonic() + INVITE_SECONDS)
    tokens: dict = field(default_factory=lambda: {role: secrets.token_urlsafe(32) for role in ("host", "guest")})
    idle: dict = field(default_factory=dict)


class Relay:
    def __init__(self, playtest=False):
        self.rooms = {}
        self.playtest = playtest
        self.attempts = {}

    async def close_room(self, room):
        if self.rooms.pop(room.code, None) is None:
            return
        for peer in (room.guest, room.pending, room.host):
            if peer and not peer.closed:
                await notice(peer, "ended")
                await peer.close()

    async def expire(self):
        while True:
            await asyncio.sleep(5)
            now = time.monotonic()
            self.attempts = {ip: value for ip, value in self.attempts.items() if value[0] + 60 > now}
            for room in list(self.rooms.values()):
                if (not room.admitted and now > room.expires) or any(now > expiry for expiry in room.idle.values()):
                    await self.close_room(room)

    async def serve(self, socket):
        room, role = None, None
        try:
            ip = socket.remote_address[0]
            start, count = self.attempts.get(ip, (time.monotonic(), 0))
            if time.monotonic() - start > 60:
                start, count = time.monotonic(), 0
            self.attempts[ip] = (start, count + 1)
            if count >= 40:
                await notice(socket, "error", message="Too many attempts. Try again in a minute.")
                return
            raw = await asyncio.wait_for(socket.recv(), 15)
            if not isinstance(raw, str) or len(raw) > 32768:
                return
            hello = json.loads(raw)
            if not isinstance(hello, dict) or hello.get("version") != WIRE_VERSION:
                await notice(socket, "error", message="Update both games to a compatible version.")
                return
            op = hello.get("op")
            if op == "host":
                proof = hello.get("proof", {})
                allowed = self.playtest and proof == {"store": "playtest"}
                if not allowed:
                    try:
                        allowed = await asyncio.to_thread(owns_full_game, proof)
                    except Exception:
                        logging.warning("Unable to verify host purchase")
                if not allowed:
                    await notice(socket, "error", message="Could not verify the Full Game purchase.")
                    return
                if len(self.rooms) >= 500:
                    await notice(socket, "error", message="All rooms are busy. Try again shortly.")
                    return
                code = "".join(secrets.choice(ALPHABET) for _ in range(8))
                while code in self.rooms:
                    code = "".join(secrets.choice(ALPHABET) for _ in range(8))
                room, role = Room(code, socket), "host"
                self.rooms[code] = room
                await notice(socket, "created", code=code, token=room.tokens[role])
            else:
                target = self.rooms.get(str(hello.get("code", "")).upper())
                if op == "join" and target and target.host and not target.admitted and not target.pending and time.monotonic() < target.expires:
                    room, role = target, "guest"
                    room.pending = socket
                    await notice(socket, "waiting")
                    await notice(room.host, "request")
                elif op == "resume" and target and hello.get("role") in ("host", "guest"):
                    role = hello["role"]
                    if role not in target.idle or time.monotonic() > target.idle[role] or not secrets.compare_digest(target.tokens[role], str(hello.get("token", ""))):
                        await notice(socket, "error", message="This session has expired.")
                        return
                    room = target
                    room.idle.pop(role)
                    setattr(room, role, socket)
                    await notice(socket, "resumed", active=room.admitted)
                    other = room.guest if role == "host" else room.host
                    if room.admitted and other:
                        await notice(other, "peer_back")
                else:
                    await notice(socket, "error", message="That invitation is unavailable or has expired.")
                    return
            async for packet in socket:
                if isinstance(packet, bytes):
                    other = room.guest if role == "host" else room.host
                    if room.admitted and getattr(room, role) is socket and other:
                        await other.send(packet)
                    continue
                if len(packet) > 1024:
                    break
                command = json.loads(packet).get("op")
                if role == "host" and command in ("accept", "decline") and room.pending:
                    pending, room.pending = room.pending, None
                    if command == "accept":
                        room.admitted = True
                        room.guest = pending
                        await notice(pending, "accepted", token=room.tokens["guest"])
                        await notice(socket, "peer_joined")
                    else:
                        await notice(pending, "error", message="The invitation was declined.")
                        await pending.close()
                elif command == "leave":
                    if room.pending is socket:
                        room.pending = None
                        await notice(room.host, "withdrawn")
                    else:
                        await self.close_room(room)
                    break
        except (ConnectionClosed, TimeoutError, ValueError, TypeError, AttributeError):
            pass
        finally:
            if room and room.code in self.rooms:
                if room.pending is socket:
                    room.pending = None
                    await notice(room.host, "withdrawn")
                elif getattr(room, role, None) is socket:
                    setattr(room, role, None)
                    room.idle[role] = time.monotonic() + RECONNECT_SECONDS
                    other = room.guest if role == "host" else room.host
                    await notice(other, "peer_away")


async def main(args):
    if args.playtest and args.bind not in ("127.0.0.1", "::1", "localhost"):
        raise SystemExit("Local playtest mode binds to loopback only.")
    if args.bind not in ("127.0.0.1", "::1", "localhost") and not (args.cert and args.key):
        raise SystemExit("Use TLS for an internet-facing relay.")
    context = None
    if args.cert:
        context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        context.load_cert_chain(args.cert, args.key)
    relay = Relay(args.playtest)
    async with websockets.serve(relay.serve, args.bind, args.port, ssl=context,
                                max_size=128 * 1024, max_queue=8, compression=None):
        await relay.expire()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--bind", default="127.0.0.1")
    parser.add_argument("--port", default=8742, type=int)
    parser.add_argument("--cert")
    parser.add_argument("--key")
    parser.add_argument("--playtest", action="store_true")
    asyncio.run(main(parser.parse_args()))
