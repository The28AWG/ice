# ice

Dart library implementing [RFC 8445](https://datatracker.ietf.org/doc/html/rfc8445)
Interactive Connectivity Establishment (ICE): candidate gathering, checklist
formation, connectivity checks, nomination, ICE restart, and keepalives.

Normative behavior is traced to spec notes in [`docs/spec/`](docs/spec/index.md);
the full RFC text is included as [`docs/rfc8445.txt`](docs/rfc8445.txt).

## Features

- Full and lite ICE agents (`IceAgent`, `LiteIceAgent`)
- Gathering (host, server-reflexive, relay), pair prioritization, checklist state machine
- STUN connectivity checks, triggered checks, role conflict handling
- Nomination (controlling/controlled), ICE conclusion, candidate release
- ICE restart, Ta/RTO pacing, keepalives
- Transport abstractions (UDP/STUN/TURN) — no hard-coded sockets in the state machine
- 330+ spec-oriented tests under `test/spec/`

## Getting started

Add to `pubspec.yaml`:

```yaml
dependencies:
  ice: ^1.0.0
```

Requires Dart SDK `^3.12.0`.

## Usage

The public API is exported from `package:ice/ice.dart`. Full ICE is a namespace
of static facades; you hold mutable `IceAgentState` and call procedures on it:

```dart
import 'package:ice/ice.dart';

var state = IceAgent.bootstrap.createInitialState(
  const IceAgentConfig(
    streamIds: ['media'],
    localImplementation: IceImplementation.full,
    peerImplementation: IceImplementation.full,
    isInitiator: true,
    localCandidates: gatheredLocals,
  ),
);

state = IceAgent.bootstrap.beginConnectivityChecks(
  state: state,
  remoteByStream: {'media': remoteCandidates},
);

// Scheduling, binding responses, nomination, restart — IceAgent.scheduling, …
```

Lite ICE uses `LiteIceAgent` instance methods
(`createState`, `concludeLiteToLiteIfReady`, …).

Wire your own `GatherTransport`, STUN/TURN clients, and signaling; the library
implements protocol logic, not a full WebRTC stack. See [`example/`](example/) for
a full peer loop.

## Example

The [`example/`](example/) package runs a two-peer connectivity demo with
WebSocket signaling (coordination only). Data flows peer-to-peer over UDP or TCP.
See [example/README.md](example/README.md) for LAN and loopback instructions.

```bash
cd example && dart pub get
dart run :ice_demo signal --host 127.0.0.1
dart run :ice_demo answerer --bind loopback --signal ws://127.0.0.1:8765
dart run :ice_demo caller --bind loopback --signal ws://127.0.0.1:8765
```

## Documentation

Public API uses dartdoc with RFC section links, spec notes, and test references.
See [docs/DOCUMENTATION.md](docs/DOCUMENTATION.md) for the comment template.

```bash
./tool/generate_api_docs.sh             # HTML API docs → docs/api/
dart run tool/check_doc_coverage.dart   # gaps in dartdoc / RFC / tests
```

Структура: [`docs/`](docs/README.md) (spec, RFC, гайды) + `docs/api/` (сгенерированный reference).

## Development

```bash
dart pub get
dart test
dcm analyze lib test
dart run tool/check_doc_coverage.dart --fail-on=error
```

See [AGENTS.md](AGENTS.md) for contributor conventions and RFC workflow.

## License

BSD 3-Clause License — see [LICENSE](LICENSE).
