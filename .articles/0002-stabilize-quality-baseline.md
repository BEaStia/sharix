# Как Collabix получил воспроизводимый Rails quality baseline

Исходный test suite не доходил до примеров: ActiveAdmin/Devise падал при загрузке, повторный boot ломал frozen autoload paths, а RuboCop ожидал отсутствующий `rubocop-rails-omakase`. Поэтому до продуктовой разработки нельзя было отличить дефект приложения от ошибки окружения.

В TASK-0002 загрузка Rails и ActiveAdmin была стабилизирована, API regression cases приведены к фактическим контрактам, а исторический lint debt вынесен в `.rubocop_todo.yml`. Это не означает, что старый код стал безупречным: baseline только делает новые нарушения видимыми и позволяет постепенно сокращать список исключений.

Финальная проверка выполнялась с PostgreSQL 16 из `docker-compose.test.yml`. Полный `RAILS_ENV=test bundle exec rspec` прошёл: 151 пример, 0 ошибок. `bundle exec rubocop --cache false` проверил 161 файл без новых offenses. Документационный аудит прошёл вместе с 7 regression specs; при этом аудитор перестал обходить сгенерированные `node_modules` и `vendor`.

Production image `collabix:task-0002` собрался с Rails assets и Vite bundle. Runtime smoke подтвердил Ruby 3.4.8 и наличие production Vite manifest. Brakeman не нашёл ошибок приложения, но оставил weak warning о завершении поддержки Rails 7.2.3 9 августа 2026 года; обновление framework намеренно вынесено в TASK-0013.

Следующий шаг — пройти review зафиксированного commit SHA. После этого baseline можно использовать как обязательную точку сравнения для следующих задач, не смешивая обновление Rails и продуктовую функциональность.
