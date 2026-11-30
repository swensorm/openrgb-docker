"""Checks that an OpenRGB SDK server is answering requests.

Usage: python3 sdk_check.py HOST [PORT]
"""

import socket
import struct
import sys

MAGIC = b"ORGB"
REQUEST_CONTROLLER_COUNT = 0
REQUEST_PROTOCOL_VERSION = 40
CLIENT_PROTOCOL_VERSION = 4


def recv_exact(sock, size):
    data = b""
    while len(data) < size:
        chunk = sock.recv(size - len(data))
        if not chunk:
            raise ConnectionError("connection closed by server")
        data += chunk
    return data


def request(sock, packet_id, payload=b""):
    sock.sendall(MAGIC + struct.pack("<III", 0, packet_id, len(payload)) + payload)
    while True:
        magic, _, reply_id, size = struct.unpack("<4sIII", recv_exact(sock, 16))
        if magic != MAGIC:
            raise ValueError(f"unexpected packet magic {magic!r}")
        body = recv_exact(sock, size)
        # The server can also push notifications (e.g. device list updates); skip them
        if reply_id == packet_id:
            return body


def main():
    host = sys.argv[1]
    port = int(sys.argv[2]) if len(sys.argv) > 2 else 6742

    with socket.create_connection((host, port), timeout=5) as sock:
        sock.settimeout(5)
        reply = request(sock, REQUEST_PROTOCOL_VERSION, struct.pack("<I", CLIENT_PROTOCOL_VERSION))
        (protocol,) = struct.unpack("<I", reply[:4])
        (controllers,) = struct.unpack("<I", request(sock, REQUEST_CONTROLLER_COUNT)[:4])

    print(f"OpenRGB SDK server responded: protocol version {protocol}, {controllers} controller(s)")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError) as error:
        print(f"OpenRGB SDK check failed: {error}", file=sys.stderr)
        sys.exit(1)
