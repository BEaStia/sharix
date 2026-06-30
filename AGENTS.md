# Правила работы с проектом

Перед изменениями прочитайте `.handoff/current-state.md`, активную задачу, связанные ADR и риски.

1. WIP равен одной задаче. Task-файл перемещается между `.tasks/todo`, `in-progress`, `ready-for-release`, `cancelled`; копии запрещены.
2. Работайте малыми связанными изменениями. Посторонний рефакторинг оформляйте отдельной задачей.
3. Для изменения поведения сначала добавьте тест, затем минимальную реализацию.
4. До готовности выполните `.quality/definition-of-done.md`, полный аудит и review текущего commit SHA.
5. `P0/P1` исправляются; `P2` исправляется либо принимается через risk/ADR; `P3` можно вернуть в backlog.
6. Значимое решение получает ADR. Изменение принятого решения создаёт новый ADR с `supersedes`-ссылкой.
7. Обновляйте radar при смене технологической позиции, risk register при изменении риска и handoff после рабочего сеанса.
8. Каждая завершённая задача создаёт русскоязычную статью по [`.articles/STYLEGUIDE.md`](.articles/STYLEGUIDE.md) с фактами, проверками и ограничениями.
9. Не используйте `--no-verify` без записанной причины; CI должен повторять локальный docs audit.
10. Для исследования кода сначала используйте codebase-memory MCP: `search_graph`, `trace_path`, `get_code_snippet`; текстовый поиск — только для строк и конфигурации.

Команды шага 0:

```bash
ruby scripts/check_docs.rb --all
bundle exec rspec spec/scripts/check_docs_spec.rb
pre-commit install --hook-type pre-commit --hook-type pre-push
```
