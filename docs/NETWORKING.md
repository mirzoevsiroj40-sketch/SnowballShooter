# Networking architecture

This document describes the current implementation in the repository. It distinguishes the dedicated-server path from relay and LAN sessions; they do not provide identical authority or security guarantees.

## Overview

```mermaid
flowchart TD
    UI[Online UI] --> NS[WebSocket client session]
    NS -->|binary protocol v1| WS[Dedicated server WebSocket hub]
    WS --> RH[RoomHost]
    RH --> SIM[MatchSim: server-simulated rooms]
    RH -->|relay room inputs| HOST[Player host device]
    HOST -->|relay snapshots| WS
    NS -->|native LAN only| ENET[ENet LAN session]
    ENET --> LHOST[LAN host device]
```

## Internet multiplayer

- Client entry point: `scripts/net_session.gd`.
- Server entry point: `scripts/dedicated_server.gd`.
- WebSocket transport: `scripts/ws_hub.gd`.
- Room and lobby state: `scripts/room_host.gd`.
- Message encoding/decoding: `scripts/net_protocol.gd`.
- Shared constants: `scripts/net_config.gd`.

The dedicated server listens on the port supplied by the `PORT` environment variable, or on port 9080 locally. The same TCP port serves a plain HTTP `GET /health` response and WebSocket game connections. In the documented Railway deployment, TLS terminates at the platform edge and clients use `wss://`.

Game messages are sent as binary WebSocket frames. The custom protocol starts with a protocol/version byte and a message-type byte, followed by type-specific fields. The current protocol constant is `1`.

### Server-simulated rooms

For non-relay rooms, `RoomHost` creates a `MatchSim`, accepts player input, and advances the simulation at the configured tick rate. The server broadcasts snapshots to connected room members. This is the dedicated-server simulation path.

### Relay rooms

When a room is configured for relay mode:
1. Guest clients send input messages to the dedicated server.
2. The server forwards those inputs to the room host.
3. The host client's `NetSession` runs the local `MatchSim`.
4. The host sends relay snapshots through the server.
5. The server broadcasts snapshots to the other room members.

The server still manages room membership and relays messages, but the host device simulates the match. Relay mode therefore trusts the host more than the server-simulated mode and should not be described as server-authoritative.

## LAN multiplayer

Native builds use `scripts/lan_session.gd` with Godot's `ENetMultiplayerPeer`:

- Game traffic: UDP port 7777.
- Discovery: UDP broadcast on port 7778.
- Host runs the room simulation locally.
- Web builds do not expose LAN discovery or LAN hosting.

LAN is intended for devices on the same local network. The host must be reachable from other devices on the LAN.

## Protocol and timing constants

Values currently defined in `scripts/net_config.gd`:

| Constant | Value | Meaning |
| --- | ---: | --- |
| `PROTOCOL` | 1 | Application protocol version |
| `TICK_HZ` | 30 | Simulation/snapshot tick target |
| `INTERP_DELAY` | 100 ms | Client snapshot interpolation delay |
| `RECONNECT_SECONDS` | 30 s | Reconnect reservation window |
| `MAX_PLAYERS` | 10 | Maximum human players in a room |
| `LAN_GAME_PORT` | 7777 | ENet game traffic |
| `LAN_DISCOVERY_PORT` | 7778 | LAN discovery broadcast |
| `DEFAULT_PORT` | 9080 | Local dedicated-server default |

The client also tracks ping, bytes sent/received, pending inputs, and optional simulated latency/packet loss for testing.

## Room features

The current room implementation includes:
- public room listing and private/password-protected rooms;
- room creation, quick match, room-code join, and reconnect;
- host selection, team assignment, ready state, and match start;
- TDM and rounds-based match configuration;
- bot fill, difficulty selection, and map selection;
- lobby chat, map voting, kick voting, and player removal.

## State and persistence

Room state, reservations, and match simulation objects are held in in-memory dictionaries in the dedicated-server process. The inspected implementation does not provide persistent accounts, durable match history, or room recovery after a server process restart.

## Operational deployment

The deployment notes are in [SERVER_DEPLOY.md](SERVER_DEPLOY.md). The documented server container builds a Linux dedicated Godot export and starts it headlessly. Railway supplies `PORT`; the service exposes `/health` for health checks.

## Known limitations and security considerations

- Relay and LAN host modes rely on a player-controlled host to simulate the match.
- Room bans are based on player nickname/state, not a durable authenticated identity.
- The current code does not establish an account-backed identity or persistent moderation system.
- The public server endpoint should be monitored and protected operationally; `/health` is an availability check, not an authentication mechanism.
- The custom WebSocket implementation and binary protocol should receive a dedicated security review before large-scale public operation.
- Networked gameplay should be tested under real packet loss, latency, reconnects, and multiple physical devices. Headless multiplayer tests are useful but do not replace external playtests.

