# frozen_string_literal: true

puts 'Seeding database...'

# Создание админа
puts 'Creating admin user...'
AdminUser.find_or_create_by!(email: 'admin@igor-pavlov.ru') do |admin|
  admin.password = 'password123'
  admin.password_confirmation = 'password123'
end

# Создание локаций
puts 'Creating locations...'

russia = Location.find_or_create_by!(name: 'Россия', location_type: :country)

regions_data = [
  { name: 'Москва и МО', parent: russia },
  { name: 'Санкт-Петербург и ЛО', parent: russia },
  { name: 'Краснодарский край', parent: russia },
  { name: 'Свердловская область', parent: russia },
  { name: 'Новосибирская область', parent: russia }
]

regions_data.each do |r|
  Location.find_or_create_by!(name: r[:name], location_type: :region, parent: r[:parent])
end

moscow_region = Location.find_by(name: 'Москва и МО')
spb_region = Location.find_by(name: 'Санкт-Петербург и ЛО')

cities_data = [
  { name: 'Москва', parent: moscow_region },
  { name: 'Санкт-Петербург', parent: spb_region },
  { name: 'Краснодар', parent: Location.find_by(name: 'Краснодарский край') },
  { name: 'Екатеринбург', parent: Location.find_by(name: 'Свердловская область') },
  { name: 'Новосибирск', parent: Location.find_by(name: 'Новосибирская область') }
]

cities_data.each do |c|
  Location.find_or_create_by!(name: c[:name], location_type: :city, parent: c[:parent])
end

# Создание ниш
puts 'Creating niches...'

# Родительские ниши
parent_niches_data = [
  { name: 'Здоровье и красота', level: :local },
  { name: 'Образование', level: :local },
  { name: 'Питание и рестораны', level: :city },
  { name: 'Развлечения', level: :city },
  { name: 'Финансы', level: :federal },
  { name: 'Транспорт', level: :federal },
  { name: 'Технологии', level: :global },
  { name: 'Мода и стиль', level: :global }
]

parent_niches_data.each do |n|
  Niche.find_or_create_by!(name: n[:name], level: n[:level])
end

# Дочерние ниши
health = Niche.find_by(name: 'Здоровье и красота')
education = Niche.find_by(name: 'Образование')
food = Niche.find_by(name: 'Питание и рестораны')
entertainment = Niche.find_by(name: 'Развлечения')
finance = Niche.find_by(name: 'Финансы')
transport = Niche.find_by(name: 'Транспорт')
tech = Niche.find_by(name: 'Технологии')
fashion = Niche.find_by(name: 'Мода и стиль')

child_niches_data = [
  # Здоровье
  { name: 'Психолог', parent: health, level: :local },
  { name: 'Нутрициолог', parent: health, level: :local },
  { name: 'Массажист', parent: health, level: :local },
  { name: 'Фитнес-тренер', parent: health, level: :local },
  { name: 'Косметолог', parent: health, level: :local },
  { name: 'Салон красоты', parent: health, level: :city },

  # Образование
  { name: 'Репетитор', parent: education, level: :local },
  { name: 'Языковая школа', parent: education, level: :city },
  { name: 'Онлайн-курсы', parent: education, level: :federal },

  # Питание
  { name: 'Кафе', parent: food, level: :city },
  { name: 'Ресторан', parent: food, level: :city },
  { name: 'Доставка еды', parent: food, level: :city },
  { name: 'Фуд-корт', parent: food, level: :city },

  # Развлечения
  { name: 'Кинотеатр', parent: entertainment, level: :city },
  { name: 'Квест-комната', parent: entertainment, level: :city },
  { name: 'Боулинг', parent: entertainment, level: :city },

  # Финансы
  { name: 'Банк', parent: finance, level: :federal },
  { name: 'Страховая компания', parent: finance, level: :federal },
  { name: 'Инвестиционный фонд', parent: finance, level: :federal },

  # Транспорт
  { name: 'Авиакомпания', parent: transport, level: :federal },
  { name: 'Каршеринг', parent: transport, level: :federal },
  { name: 'Такси', parent: transport, level: :city },

  # Технологии
  { name: 'IT-компания', parent: tech, level: :global },
  { name: 'Стартап', parent: tech, level: :global },
  { name: 'Маркетплейс', parent: tech, level: :global },

  # Мода
  { name: 'Бренд одежды', parent: fashion, level: :global },
  { name: 'Модельное агентство', parent: fashion, level: :city },
  { name: 'Стилист', parent: fashion, level: :local }
]

child_niches_data.each do |n|
  Niche.find_or_create_by!(name: n[:name], level: n[:level], parent: n[:parent])
end

# Комплементарность ниш
puts 'Creating niche complementarities...'

complementarities_data = [
  { niche: 'Нутрициолог', complementary: 'Фитнес-тренер', score: 0.9, rel: 'synergy' },
  { niche: 'Психолог', complementary: 'Фитнес-тренер', score: 0.7, rel: 'cross_sell' },
  { niche: 'Массажист', complementary: 'Салон красоты', score: 0.85, rel: 'chain' },
  { niche: 'Косметолог', complementary: 'Салон красоты', score: 0.9, rel: 'chain' },
  { niche: 'Кафе', complementary: 'Кинотеатр', score: 0.8, rel: 'cross_sell' },
  { niche: 'Ресторан', complementary: 'Кинотеатр', score: 0.75, rel: 'cross_sell' },
  { niche: 'Онлайн-курсы', complementary: 'IT-компания', score: 0.85, rel: 'synergy' },
  { niche: 'Репетитор', complementary: 'Языковая школа', score: 0.9, rel: 'chain' }
]

complementarities_data.each do |c|
  niche = Niche.find_by(name: c[:niche])
  comp = Niche.find_by(name: c[:complementary])
  next unless niche && comp

  NicheComplementarity.find_or_create_by!(niche: niche, complementary_niche: comp) do |nc|
    nc.compatibility_score = c[:score]
    nc.relationship = c[:rel]
  end
end

# Создание карточек (по 40 на каждый уровень)
puts 'Creating cards...'

# Локальные карточки (40 шт) — частные специалисты и микробизнес
local_cards = [
  'Психолог', 'Нутрициолог', 'Массажист', 'Репетитор', 'Фотограф',
  'Визажист', 'Тату-мастер', 'Парикмахер', 'Мастер маникюра', 'Флорист',
  'Дизайнер интерьеров', 'Персональный тренер', 'Коуч', 'Стилист', 'Кондитер',
  'Швея/Портной', 'Копирайтер', 'SMM-специалист', 'Бухгалтер', 'Юрист',
  'Ветеринар', 'Логопед', 'Остеопат', 'Диетолог', 'Астролог',
  'Художник', 'Мастер по ремонту', 'Сантехник', 'Электрик', 'Клинер',
  'Няня', 'Тамада/Ведущий', 'DJ', 'Видеограф', 'Таргетолог',
  'Веб-дизайнер', 'Мастер по бровям', 'Барбер', 'Гончар', 'Кинолог'
]
local_cards.each do |name|
  niche = Niche.find_by(name: name)
  Card.find_or_create_by!(name: name, level: :local, niche: niche)
end

# Городские карточки (40 шт) — локальный бизнес
city_cards = [
  'Кафе', 'Кинотеатр', 'Фитнес-центр', 'Салон красоты', 'Автомойка',
  'Языковая школа', 'Ресторан', 'Квест-комната', 'Боулинг', 'Доставка еды',
  'Цветочный магазин', 'Пекарня', 'Барбершоп', 'Автосервис', 'Фотостудия',
  'Коворкинг', 'Антикафе', 'Батутный центр', 'Детский центр', 'Зоомагазин',
  'Аптека', 'Книжный магазин', 'Магазин одежды', 'Шоурум', 'Кофейня',
  'Пиццерия', 'Суши-бар', 'Прачечная', 'Химчистка', 'Типография',
  'Фермерский рынок', 'Винотека', 'Спа-салон', 'Стоматология', 'Оптика',
  'Турагентство', 'Ломбард', 'Хостел', 'Караоке', 'Картинг'
]
city_cards.each do |name|
  niche = Niche.find_by(name: name)
  Card.find_or_create_by!(name: name, level: :city, niche: niche)
end

# Федеральные карточки (40 шт) — крупные российские компании
federal_cards = [
  'Сбер', 'Аэрофлот', 'МТС', 'Яндекс', 'Ozon',
  'Wildberries', 'Тинькофф', 'ВТБ', 'РЖД', 'Лента',
  'Магнит', 'X5 Group', 'Ростелеком', 'Мегафон', 'Билайн',
  'Авито', 'Lamoda', 'СберМаркет', 'Додо Пицца', 'Яндекс.Еда',
  'Газпром', 'Лукойл', 'Норникель', 'Почта России', 'DNS',
  'М.Видео', 'Связной', 'Спортмастер', 'Детский мир', 'Лэтуаль',
  'Золотое яблоко', 'Ситимобил', 'Самокат', 'ВкусВилл', 'Fix Price',
  'Циан', 'HeadHunter', 'Skillbox', 'Geekbrains', 'Skyeng'
]
federal_cards.each do |name|
  Card.find_or_create_by!(name: name, level: :federal)
end

# Глобальные карточки (40 шт) — мировые бренды и знаменитости
global_cards = [
  'Nike', 'Apple', 'Tesla', 'Netflix', 'Amazon',
  'Google', 'Microsoft', 'Samsung', 'Coca-Cola', "McDonald's",
  'Adidas', 'IKEA', 'Zara', 'H&M', 'Louis Vuitton',
  'Gucci', 'Ferrari', 'BMW', 'Mercedes-Benz', 'Red Bull',
  'Spotify', 'Disney', 'Sony', 'Adobe', 'Uber',
  'Airbnb', 'SpaceX', 'Meta (Facebook)', 'TikTok', 'YouTube',
  'Джонни Депп', 'Илон Маск', 'Опра Уинфри', 'Рианна', 'Дуэйн Джонсон',
  'LEGO', 'Rolex', 'Chanel', 'Starbucks', 'Visa'
]
global_cards.each do |name|
  Card.find_or_create_by!(name: name, level: :global)
end

# Специальные карточки
special_cards_data = [
  { name: 'Сосед слева', type: 'neighbor_left', desc: 'Придумайте коллаборацию с игроком слева' },
  { name: 'Сосед справа', type: 'neighbor_right', desc: 'Придумайте коллаборацию с игроком справа' },
  { name: 'Выбор модератора', type: 'moderator_choice', desc: 'Модератор выбирает партнера для вашей коллаборации' },
  { name: 'Свободный выбор', type: 'free_choice', desc: 'Выберите любого партнера для коллаборации' },
  { name: 'Обмен карточками', type: 'swap_card', desc: 'Обменяйтесь карточками с другим игроком' },
  { name: 'Удвоение фишек', type: 'double_chips', desc: 'Удвоение фишек за этот ход' },
  { name: 'Дополнительный ход', type: 'extra_turn', desc: 'Получите дополнительный ход' },
  { name: 'Вызов', type: 'challenge', desc: 'Придумайте коллаборацию за 2 минуты!' },
  { name: 'Командная коллаборация', type: 'team_collab', desc: 'Объединитесь с соседями для общей идеи' },
  { name: 'Джокер', type: 'wildcard', desc: 'Выберите карточку любого уровня' }
]

special_cards_data.each do |sc|
  Card.find_or_create_by!(name: sc[:name], special: true, special_type: sc[:type]) do |card|
    card.level = :local
    card.description = sc[:desc]
  end
end

# Создание квестов
puts 'Creating quests...'

quests_data = [
  # --- Collaboration quests ---
  {
    title: 'Коллаборация со смежной нишей',
    description: 'Придумайте коллаборацию с партнером из смежной ниши',
    instructions: 'Вам будет выдана карточка с партнером из смежной ниши. За 5 минут придумайте идею коллаборации. После выполнения вы получите контакты реальных партнеров из этой ниши.',
    quest_type: :collaboration,
    difficulty: :easy,
    reward_chips: 1
  },
  {
    title: 'Быстрая коллаборация',
    description: 'Придумайте коллаборацию за 3 минуты',
    instructions: 'Экспресс-задание: быстро придумайте идею коллаборации с партнером из карточки. Контакты партнеров из ниши будут отправлены после выполнения.',
    quest_type: :collaboration,
    time_limit_minutes: 3,
    difficulty: :medium,
    reward_chips: 2
  },
  {
    title: 'Глубокий анализ',
    description: 'Проведите детальный анализ потенциальной коллаборации',
    instructions: 'Опишите подробно: целевую аудиторию, механику, ожидаемый результат, каналы продвижения. После выполнения — контакты партнеров.',
    quest_type: :collaboration,
    time_limit_minutes: 10,
    difficulty: :hard,
    reward_chips: 3
  },
  {
    title: 'Совместный продукт',
    description: 'Придумайте совместный продукт или услугу',
    instructions: 'Вам выдана карточка партнера. Придумайте совместный продукт/услугу, которую вы могли бы продавать вместе. Опишите: название, цену, целевую аудиторию.',
    quest_type: :collaboration,
    time_limit_minutes: 7,
    difficulty: :medium,
    reward_chips: 2
  },
  {
    title: 'Кросс-маркетинг',
    description: 'Разработайте план кросс-маркетинга',
    instructions: 'Придумайте совместную маркетинговую акцию с партнером из карточки. Как вы продвигаете друг друга? Какие каналы используете?',
    quest_type: :collaboration,
    time_limit_minutes: 5,
    difficulty: :easy,
    reward_chips: 1
  },
  # --- Networking quests ---
  {
    title: 'Нетворкинг',
    description: 'Установите контакт с потенциальным партнером',
    instructions: 'Напишите предложенному партнеру и обсудите возможность коллаборации. Награда начисляется после подтверждения контакта.',
    quest_type: :networking,
    difficulty: :medium,
    reward_chips: 2
  },
  {
    title: 'Первое знакомство',
    description: 'Представьтесь и узнайте о бизнесе партнера',
    instructions: 'Напишите предложенному партнеру. Узнайте: чем занимается, какие задачи решает, что ищет в коллаборации. Поделитесь информацией о своём бизнесе.',
    quest_type: :networking,
    difficulty: :easy,
    reward_chips: 1
  },
  {
    title: 'Деловое предложение',
    description: 'Отправьте партнеру конкретное предложение о сотрудничестве',
    instructions: 'Подготовьте и отправьте конкретное предложение о сотрудничестве с описанием выгоды для обеих сторон.',
    quest_type: :networking,
    difficulty: :hard,
    reward_chips: 3
  },
  # --- Unconventional quests ---
  {
    title: 'Неочевидная коллаборация',
    description: 'Придумайте коллаборацию с компанией из совершенно другой сферы',
    instructions: 'Вам будет выдана карточка из другой сферы. Опишите 3 гипотезы синергии: 1) Совместный продукт, 2) Обмен аудиторией, 3) Совместный контент. После выполнения — контакты партнеров.',
    quest_type: :unconventional,
    difficulty: :hard,
    reward_chips: 3
  },
  {
    title: 'Коллаборация мечты',
    description: 'Придумайте фантастическую коллаборацию без ограничений',
    instructions: 'Карточка из другой сферы — ваш вызов! Забудьте об ограничениях. Опишите 3 гипотезы: как бы выглядело идеальное партнерство? Что бы вы сделали вместе?',
    quest_type: :unconventional,
    time_limit_minutes: 7,
    difficulty: :medium,
    reward_chips: 2
  },
  {
    title: 'Безумная идея',
    description: 'Самая необычная коллаборация',
    instructions: 'Карточка из совсем другой сферы! Придумайте максимально безумную, но реализуемую идею. 3 гипотезы: почему это сработает? Креативность приветствуется!',
    quest_type: :unconventional,
    time_limit_minutes: 5,
    difficulty: :hard,
    reward_chips: 3
  }
]

quests_data.each do |q|
  Quest.find_or_create_by!(title: q[:title]) do |quest|
    quest.description = q[:description]
    quest.instructions = q[:instructions]
    quest.quest_type = q[:quest_type]
    quest.difficulty = q[:difficulty] || :medium
    quest.time_limit_minutes = q[:time_limit_minutes] || 5
    quest.reward_chips = q[:reward_chips] || 1
    quest.active = true
  end
end

puts 'Seeding completed!'
puts 'Created:'
puts "  - 1 admin user (admin@igor-pavlov.ru / password123)"
puts "  - #{Location.count} locations"
puts "  - #{Niche.count} niches"
puts "  - #{NicheComplementarity.count} niche complementarities"
puts "  - #{Card.count} cards"
puts "  - #{Quest.count} quests"
