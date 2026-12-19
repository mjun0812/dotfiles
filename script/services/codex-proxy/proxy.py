"""Codexの同期質問を、TUIが自動回答しない形で中継する。"""

import asyncio
import json
import signal
from pathlib import Path

from websockets.asyncio.client import unix_connect
from websockets.asyncio.connection import Connection
from websockets.asyncio.server import ServerConnection, unix_serve

HOME = Path.home()
SOCKET = HOME / ".local/share/codex-proxy/proxy.sock"
DAEMON = HOME / ".codex/app-server-control/app-server-control.sock"
QUESTION = "item/tool/requestUserInput"
# Codex RemoteWebSocketと同じ上限。ローカル接続では圧縮と定期pingは不要。
OPTIONS = {"max_size": 128 << 20, "compression": None, "ping_interval": None}


async def main() -> None:
    """Codex TUIからの接続をUnixソケットで待つ。"""
    stop = asyncio.Event()
    asyncio.get_running_loop().add_signal_handler(signal.SIGTERM, stop.set)
    async with unix_serve(bridge, SOCKET, **OPTIONS):
        await stop.wait()


async def bridge(tui: ServerConnection) -> None:
    """TUIごとにdaemonへ接続し、片方が切断したら両方向の転送を終える。"""
    async with unix_connect(DAEMON, uri="ws://localhost/rpc", **OPTIONS) as daemon:
        tasks = [
            asyncio.create_task(relay(tui, daemon)),
            asyncio.create_task(relay(daemon, tui, to_tui=True)),
        ]
        done, pending = await asyncio.wait(tasks, return_when=asyncio.FIRST_COMPLETED)
        for task in pending:
            task.cancel()
        for task in done:
            task.result()


async def relay(src: Connection, dst: Connection, *, to_tui: bool = False) -> None:
    """daemonからTUIへの同期質問だけを書き換える。"""
    async for data in src:
        if to_tui and isinstance(data, str) and QUESTION in data:
            msg = json.loads(data)
            if msg.get("method") == QUESTION and msg["params"]["isBlocking"] is False:
                msg["params"]["isBlocking"] = True
                data = json.dumps(msg, ensure_ascii=False)
        await dst.send(data)


if __name__ == "__main__":
    asyncio.run(main())
