# Документация API

Руководство по dartdoc для публичного API пакета `ice`. Нормативное поведение —
[RFC 8445](https://datatracker.ietf.org/doc/html/rfc8445); детали реализации —
[`docs/spec/`](spec/index.md).

## Обязательные элементы

| Элемент | Где обязателен | Формат |
|---------|----------------|--------|
| Краткое описание | Все публичные типы, поля, методы, top-level функции | Первая строка `///` |
| RFC | Модули gathering, checklist, connectivity, nomination, restart, keepalive, agent | `RFC 8445 §X.Y.Z` + ссылка |
| Spec | Процедуры RFC | `Spec: docs/spec/sections/...` |
| Tests | Публичные функции и фасады | `Tests: test/spec/rfc_...` |
| Example | Сложные entry points (`IceAgent`, gather, restart) | Блок ` ```dart ` в dartdoc |

## Шаблон dartdoc

```dart
/// Вычисляет pair priority для пары кандидатов.
///
/// RFC 8445
/// [§6.1.2.3](https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.3).
///
/// Spec: `docs/spec/sections/6_1_2_3_pair_priority.md`.
/// Tests: `test/spec/rfc_6_1_2_3_pair_priority_test.dart`.
///
/// ```dart
/// final priority = computePairPriority(
///   controllingPriority: 2_130_706_431,
///   controlledPriority: 1_000,
/// );
/// ```
int computePairPriority({...}) { ... }
```

### Ссылки на RFC

Используйте стабильные URL IETF Datatracker:

- Раздел: `https://datatracker.ietf.org/doc/html/rfc8445#section-6.1.2.3`
- Подраздел: замените точки в номере на дефисы в якоре (`§7.2.5.1` → `#section-7.2.5.1`)

Краткая форма в первой строке допустима: `/// Pair priority (§6.1.2.3).`

### Ссылки на spec и тесты

Пути от корня репозитория (не `package:` URI) — они читаемы в IDE и в CI-отчёте:

- `Spec: docs/spec/sections/6_1_2_3_pair_priority.md`
- `Tests: test/spec/rfc_6_1_2_3_pair_priority_test.dart`

Имя spec-теста зеркалирует раздел: `rfc_<section>_<topic>_test.dart`.

### Типы и value objects (`lib/src/types/`)

RFC-ссылка на §4 (terminology) или соответствующий раздел. Пример использования —
создание значения для теста или signaling.

## Проверка покрытия

```bash
dart run tool/check_doc_coverage.dart
dart run tool/check_doc_coverage.dart --report=markdown
dart run tool/check_doc_coverage.dart --fail-on=error
dart run tool/check_doc_coverage.dart --list-inherited   # символы без собственного dartdoc
```

Инструмент:

1. Сканирует экспорт из `lib/ice.dart`.
2. Проверяет наличие и длину dartdoc.
3. Для протокольных модулей — ссылку на RFC 8445.
4. Ищет упоминание теста в dartdoc или автоматически связывает символ с `test/spec/` и `test/unit/`.

Рекомендуется запускать перед PR вместе с `dart test` и `dcm analyze`.

## DCM и длинные dartdoc

DCM считает две метрики размера функции:

| Метрика | Учитывает `///` | Лимит в проекте |
|---------|-----------------|-----------------|
| `source-lines-of-code` (SLOC) | нет | **40** — нормативный лимит AGENTS.md |
| `lines-of-code` (LOC) | да | 65 — запас под блок RFC/Spec/Tests |

Игнорировать dartdoc в LOC **нельзя** ([документация DCM](https://dcm.dev/docs/metrics/function/lines-of-code/)).
Поэтому pre-commit опирается на SLOC; развёрнутые комментарии не нужно сжимать,
если тело функции укладывается в 40 SLOC.

## Генерация HTML-документации

API reference генерируется в `docs/api/` (не в `doc/api/`):

```bash
./tool/generate_api_docs.sh
# или: dart doc -o docs/api .
```

Просмотр локально (нужен HTTP-сервер):

```bash
dart pub global activate dhttpd
dart pub global run dhttpd --path docs/api
```

См. также [`docs/README.md`](README.md).

## Чеклист для нового публичного API

1. Добавить/обновить `docs/spec/sections/<section>.md` (маппинг, MUST).
2. Реализовать код с dartdoc по шаблону выше.
3. Добавить `test/spec/rfc_<section>_test.dart` с комментарием `// RFC 8445 §X.Y.Z`.
4. Прогнать `dart run tool/check_doc_coverage.dart --fail-on=error`.
