# ICE (RFC 8445) — руководство для ИИ-агентов

Dart-библиотека Interactive Connectivity Establishment. **Единственный нормативный источник — [RFC 8445](docs/rfc8445.txt).**

## Перед любой задачей

1. Прочитать `docs/spec/index.md` и соответствующий файл в `docs/spec/sections/`.
2. Найти раздел RFC по ссылке `@rfc8445 §X.Y.Z` в spec-контексте.
3. Реализовать **только** запрошенный раздел; не смешивать соседние процедуры.
4. Добавить/обновить тесты с привязкой к тому же разделу RFC.
5. Пройти проверку spec-compliance (чеклист в spec-файле).
6. Добавить dartdoc по шаблону из `docs/DOCUMENTATION.md`; прогнать `dart run tool/check_doc_coverage.dart`.

## Структура пакета

```
lib/
  ice.dart                 # публичный API
  src/
    types/                 # value types, enums (Candidate, PairState, …)
    errors/                # sealed IceException иерархия
    transport/             # абстракции UDP/STUN/TURN (интерфейсы)
    gathering/               # §5 — сбор кандидатов
    checklist/               # §6.1.2 — чеклисты и пары
    connectivity/            # §7 — connectivity checks
    nomination/              # §8 — номинация и завершение
    restart/                 # §9
    keepalive/               # §11
    agent/                   # оркестрация (IceAgent), делегирует в модули
test/
  unit/                    # чистая логика, без сети
  spec/                    # тесты по разделам RFC (зеркало docs/spec/sections/)
  fixtures/                # пакеты STUN, кандидаты, сценарии из §15
```

## Жёсткие ограничения

| Правило | Лимит |
|---------|-------|
| Файл | ≤ 250 LOC (без комментариев) |
| Класс | 1 публичный тип на файл; исключение: `sealed` + подтипы в одном файле |
| Метод | ≤ 40 SLOC (тело без dartdoc), ≤ 4 параметра (см. правило input-классов ниже) |
| Цикломатическая сложность | ≤ 12 |
| Вложенность | ≤ 4 |
| Наследование | только `sealed`/`enum`; поведение — композиция и делегаты |

## Обработка ошибок

- `sealed class IceException` с подтипами по категориям RFC (role conflict, timeout, icmp, …).
- Протокольные сбои — **не** `Exception` из dart:core; возвращать `Result<T, IceException>` или бросать `IceException`.
- `catch` только с `on IceException` / `on SocketException`; без голого `catch`.

## Тесты

- Каждая публичная функция/state transition → минимум один unit-тест.
- Имя файла: `test/spec/rfc_<section>_<name>_test.dart` (например `rfc_6_1_2_3_pair_priority_test.dart`).
- В каждом тесте: комментарий `// RFC 8445 §6.1.2.3`.
- Сценарии из RFC §15 — отдельные integration-тесты.

## Input/context-классы

Новый `*Input` / `*Context` / `*Query` — только если набор параметров повторяется
в ≥ 2 местах **или** описывает устойчивую доменную операцию ICE. Иначе — дробить
функцию или выносить подмодуль, а не оборачивать аргументы в класс.

Input-класс **не** решает LOC, complexity и coupling — для этого нужен реальный
рефакторинг.

## Проверка соответствия спецификации

Перед завершением задачи агент заполняет в spec-файле секцию **Implementation status** и прогоняет чеклист **Normative requirements**.

После рефакторинга под метрики — обязательно сравнить HIGH/VERY HIGH до и после;
новые нарушения в других файлах означают, что решение перенесло проблему, а не
устранило её.

Команды:

```bash
dart test
dcm analyze lib test
dcm calculate-metrics --reporter=console lib
dart run tool/check_doc_coverage.dart --fail-on=error
./tool/generate_api_docs.sh   # HTML → docs/api/
```

## Запрещено

- Отклоняться от RFC без явной пометки `// DEVIATION: <причина>` и записи в spec-файле.
- Использовать `Stream` для протокольных циклов (предпочитать `for`, явные очереди).
- Добавлять зависимости без проверки через Sonatype MCP.
- Реализовыть lite/full в одном методе — разделять по `§5.2`, `§6.2`, `§8.2`.
