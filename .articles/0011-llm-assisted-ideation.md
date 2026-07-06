# Как добавить LLM в Collabix и не отдать ему управление продуктом

Статические подсказки делают квесты предсказуемыми, но быстро повторяются. Заменять ими правила игры, ROI или верификацию нельзя: генеративный ответ нестабилен и зависит от внешнего сервиса. Поэтому TASK-0011 добавляет отдельный optional assistant, а не новое доменное ядро.

Граница разделена на два слоя. `Llm::OpenAiCompatibleProvider` отвечает за HTTP transport, timeout и provider response. `LlmIdeationService` проверяет явный consent, собирает минимизированный prompt, ограничивает output budget, валидирует схему и возвращает пустой Hash при любой ошибке. Квесты и endpoint игровой комнаты после этого используют прежние детерминированные тексты.

В provider не уходят название компании, контакты, ИНН, Telegram username и свободное описание. Передаются ниша, география, уровень и curated text карточки или квеста. Событие `llm.ideation.collabix` и usage record содержат только технические metadata; prompt и response body не логируются. Пользователь включает и отзывает consent в web-анкете, а PostgreSQL reservation ограничивает дневное число запросов.

Полный RSpec прошёл: 161 пример без ошибок. RuboCop проверил 171 файл без offenses, Brakeman не нашёл новых application warnings, production image собрался и загрузил provider class. Offline dataset дал baseline 9.03, candidate 17.0 и delta 7.97. Эта цифра проверяет regression-критерии actionability/specificity, но не доказывает пользовательскую ценность: её должен измерить пилот TASK-0010.

Визуальный browser smoke не выполнен: встроенный browser runtime не запустился из-за sandbox configuration error. Vite build и request specs подтверждают сборку и сохранение consent, но внешний вид checkbox требует отдельного browser QA. Следующий шаг — review зафиксированного SHA и, после исправления browser runtime, короткая проверка `/onboarding` на desktop и mobile.
