# ICE demo (`ice_example`)

Демо [RFC 8445](https://datatracker.ietf.org/doc/html/rfc8445) ICE: два peer'а
устанавливают связь и обмениваются тестовым сообщением **напрямую** (UDP или TCP).
WebSocket signaling используется **только** для координации — передачи ICE-параметров
(кандидаты, credentials).

```
  ┌─────────┐     offer/answer (WS)     ┌─────────┐
  │ caller  │◄─────────────────────────►│answerer │
  └────┬────┘                           └────┬────┘
       │         signaling server              │
       └──────────────┬──────────────────────┘
                      │
              STUN checks + data
              (UDP или TCP, напрямую)
```

## Требования

- Dart SDK ^3.12 (`dart --version`)
- Сетевая связность между машинами (LAN) или `--bind loopback` на одной машине
- Открытые UDP/TCP порты в фаерволе (для ICE data/checks)

## Подготовка

```bash
cd example
dart pub get
```

---

## Тест в LAN (две машины)

На **машине A** (signaling + answerer), подставьте LAN-IP машины A (`192.168.1.10`):

```bash
# Терминал 1 — signaling на всех интерфейсах
dart run :ice_demo signal --host 0.0.0.0

# Терминал 2 — answerer
dart run :ice_demo answerer --signal ws://192.168.1.10:8765
```

На **машине B** (caller):

```bash
dart run :ice_demo caller --signal ws://192.168.1.10:8765
```

Порядок запуска `caller` и `answerer` не важен — обмен начнётся, когда оба
подключатся к signaling. Signaling-сервер (`signal`) должен быть запущен первым.

По умолчанию `--bind auto` собирает host-кандидаты на всех gatherable IPv4
интерфейсах (без loopback), через `gatherHostCandidates` из библиотеки `ice`.

### TCP в LAN

```bash
# Машина A
dart run :ice_demo signal --host 0.0.0.0 --port 8766
dart run :ice_demo answerer --transport tcp --ice-port 9000 --signal ws://192.168.1.10:8766

# Машина B
dart run :ice_demo caller --transport tcp --signal ws://192.168.1.10:8766
```

`--ice-port` фиксирует listen-порт ICE (удобно для фаервола и `nc -vz`). Без него ОС
назначает ephemeral-порт при каждом запуске.

---

## Тест на одной машине (loopback)

```bash
dart run :ice_demo signal --host 127.0.0.1
dart run :ice_demo answerer --bind loopback --signal ws://127.0.0.1:8765
dart run :ice_demo caller --bind loopback --signal ws://127.0.0.1:8765
```

---

## Компиляция и запуск бинарника

```bash
cd example
dart pub get
mkdir -p build
dart compile exe bin/ice_demo.dart -o build/ice_demo
```

```bash
# LAN (машина A)
./build/ice_demo signal --host 0.0.0.0
./build/ice_demo answerer --signal ws://192.168.1.10:8765

# LAN (машина B)
./build/ice_demo caller --signal ws://192.168.1.10:8765
```

---

## Аргументы CLI

```
dart run :ice_demo <роль> [опции]
```

| Роль | Синонимы | Назначение |
|------|----------|------------|
| `signal` | `signaling` | WebSocket hub |
| `caller` | `offerer` | Инициатор (controlling) |
| `answerer` | `answer`, `waiter` | Отвечающий (controlled) |

| Опция | По умолчанию | Описание |
|-------|--------------|----------|
| `--bind` | `auto` | `auto` — LAN IPv4; `loopback` — 127.0.0.1; или явный IP |
| `--transport` | `udp` | `udp` или `tcp` |
| `--host` | `0.0.0.0` | Адрес bind signaling-сервера |
| `--port` | `8765` | Порт signaling |
| `--ice-port` | ephemeral | Фиксированный UDP/TCP listen-порт peer'а (caller/answerer) |
| `--signal` | `ws://<host>:<port>` | URL WebSocket для peer'ов. **Обязателен** с reachable IP, если `--host 0.0.0.0` |

При успехе в логах: `Sent direct udp/tcp: "Hello from …"` и `Received direct …`.

---

## Структура

| Файл | Назначение |
|------|------------|
| `lib/local_hosts.dart` | Discovery интерфейсов, `resolveBindHosts` |
| `lib/peer_bind_config.dart` | Парсинг `--bind` |
| `lib/host_candidates.dart` | `gatherHostCandidates` для примера |
| `lib/udp_peer_transport.dart` | UDP на каждом интерфейсе |
| `lib/tcp_peer_transport.dart` | TCP passive listen |

## Ограничения демо

- **Нет STUN/TURN** — только host-кандидаты; за NAT/интернетом без srflx/relay связь может не установиться.
- Оба peer'а должны использовать один `--transport`.
- Фаервол должен пропускать UDP/TCP порты ICE (ephemeral или `--ice-port`).
