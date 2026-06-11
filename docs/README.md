# Документация проекта

| Путь | Содержимое |
|------|------------|
| [`spec/`](spec/index.md) | Заметки по реализации RFC 8445 (маппинг, MUST, чеклисты) |
| [`rfc8445.txt`](rfc8445.txt) | Полный текст RFC 8445 |
| [`DOCUMENTATION.md`](DOCUMENTATION.md) | Шаблон dartdoc и проверка покрытия |
| [`api/`](api/) | **Генерируется** — HTML API reference (`dart doc`) |

Сгенерировать API docs:

```bash
./tool/generate_api_docs.sh
# или: dart doc -o docs/api .
```

Папка `docs/api/` в `.gitignore` — не коммитится.
