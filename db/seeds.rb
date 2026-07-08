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

# Стартовые партнеры
puts 'Creating partner profiles...'

moscow = Location.find_by(name: 'Москва')
spb = Location.find_by(name: 'Санкт-Петербург')
krasnodar = Location.find_by(name: 'Краснодар')
ekb = Location.find_by(name: 'Екатеринбург')
novosibirsk = Location.find_by(name: 'Новосибирск')

partner_seeds = [
  {
    company_name: 'WellFit Studio',
    contact_email: 'hello@wellfit.studio',
    password: 'password123',
    level: :local,
    partner_type: :owner,
    verified: true,
    active: true,
    rating: 4.8,
    collaboration_budget: 120_000,
    website: 'https://wellfit.studio',
    inn: '7701000001',
    contact_phone: '+7 (999) 100-00-01',
    telegram_username: '@wellfitstudio',
    niche_names: ['Фитнес-тренер', 'Нутрициолог'],
    location: moscow,
    kpi: { average_check: 45_000, nps_score: 82, deal_cycle_days: 18, monthly_clients: 120, conversion_rate: 12.5 },
    services: [
      { name: 'Пробная тренировка', price_from: 2_500, price_to: 4_000, duration_days: 1 },
      { name: 'Абонемент 8 занятий', price_from: 14_000, price_to: 18_000, duration_days: 30 }
    ]
  },
  {
    company_name: 'CitySmile Clinic',
    contact_email: 'partner@citysmile.clinic',
    password: 'password123',
    level: :city,
    partner_type: :marketing,
    verified: true,
    active: true,
    rating: 4.6,
    collaboration_budget: 180_000,
    website: 'https://citysmile.clinic',
    inn: '7802000002',
    contact_phone: '+7 (999) 100-00-02',
    telegram_username: '@citysmileclinic',
    niche_names: ['Косметолог', 'Салон красоты'],
    location: spb,
    kpi: { average_check: 12_000, nps_score: 79, deal_cycle_days: 9, monthly_clients: 260, conversion_rate: 18.2 },
    services: [
      { name: 'Комплексная чистка', price_from: 7_000, price_to: 12_000, duration_days: 1 },
      { name: 'Курс уходов', price_from: 28_000, price_to: 36_000, duration_days: 21 }
    ]
  },
  {
    company_name: 'EduWave School',
    contact_email: 'hi@eduwave.school',
    password: 'password123',
    level: :city,
    partner_type: :owner,
    verified: true,
    active: true,
    rating: 4.7,
    collaboration_budget: 95_000,
    website: 'https://eduwave.school',
    inn: '7703000003',
    contact_phone: '+7 (999) 100-00-03',
    telegram_username: '@eduwaveschool',
    niche_names: ['Репетитор', 'Языковая школа', 'Онлайн-курсы'],
    location: moscow,
    kpi: { average_check: 22_000, nps_score: 86, deal_cycle_days: 14, monthly_clients: 160, conversion_rate: 16.4 },
    services: [
      { name: 'Мини-курс', price_from: 9_000, price_to: 15_000, duration_days: 14 },
      { name: 'Корпоративное обучение', price_from: 45_000, price_to: 85_000, duration_days: 30 }
    ]
  },
  {
    company_name: 'TasteLab Cafe',
    contact_email: 'team@tastelab.cafe',
    password: 'password123',
    level: :city,
    partner_type: :owner,
    verified: true,
    active: true,
    rating: 4.5,
    collaboration_budget: 140_000,
    website: 'https://tastelab.cafe',
    inn: '2304000004',
    contact_phone: '+7 (999) 100-00-04',
    telegram_username: '@tastelabcafe',
    niche_names: ['Кафе', 'Ресторан', 'Кофейня'],
    location: krasnodar,
    kpi: { average_check: 1_100, nps_score: 74, deal_cycle_days: 6, monthly_clients: 1450, conversion_rate: 22.1 },
    services: [
      { name: 'Кофе-брейк для мероприятий', price_from: 8_000, price_to: 18_000, duration_days: 1 },
      { name: 'Кейтеринг', price_from: 35_000, price_to: 120_000, duration_days: 2 }
    ]
  },
  {
    company_name: 'CinemaPoint',
    contact_email: 'booking@cinemapoint.ru',
    password: 'password123',
    level: :city,
    partner_type: :marketing,
    verified: true,
    active: true,
    rating: 4.4,
    collaboration_budget: 200_000,
    website: 'https://cinemapoint.ru',
    inn: '6605000005',
    contact_phone: '+7 (999) 100-00-05',
    telegram_username: '@cinemapoint',
    niche_names: ['Кинотеатр', 'Квест-комната', 'Боулинг'],
    location: ekb,
    kpi: { average_check: 850, nps_score: 71, deal_cycle_days: 4, monthly_clients: 3400, conversion_rate: 26.3 },
    services: [
      { name: 'Премьера для бренда', price_from: 40_000, price_to: 90_000, duration_days: 1 },
      { name: 'Семейный показ', price_from: 22_000, price_to: 55_000, duration_days: 1 }
    ]
  },
  {
    company_name: 'FinFlow Consulting',
    contact_email: 'hello@finflow.consulting',
    password: 'password123',
    level: :federal,
    partner_type: :owner,
    verified: true,
    active: true,
    rating: 4.9,
    collaboration_budget: 260_000,
    website: 'https://finflow.consulting',
    inn: '7706000006',
    contact_phone: '+7 (999) 100-00-06',
    telegram_username: '@finflowconsulting',
    niche_names: ['Банк', 'Страховая компания', 'Инвестиционный фонд'],
    location: moscow,
    kpi: { average_check: 185_000, nps_score: 88, deal_cycle_days: 28, monthly_clients: 42, conversion_rate: 9.4 },
    services: [
      { name: 'Финансовая стратегия', price_from: 120_000, price_to: 240_000, duration_days: 21 },
      { name: 'Пакет для старта', price_from: 65_000, price_to: 110_000, duration_days: 10 }
    ]
  },
  {
    company_name: 'AeroShare',
    contact_email: 'partners@aero-share.ru',
    password: 'password123',
    level: :federal,
    partner_type: :marketing,
    verified: true,
    active: true,
    rating: 4.3,
    collaboration_budget: 300_000,
    website: 'https://aero-share.ru',
    inn: '7707000007',
    contact_phone: '+7 (999) 100-00-07',
    telegram_username: '@aeroshare',
    niche_names: ['Авиакомпания', 'Каршеринг', 'Такси'],
    location: moscow,
    kpi: { average_check: 52_000, nps_score: 77, deal_cycle_days: 24, monthly_clients: 310, conversion_rate: 11.8 },
    services: [
      { name: 'Промо-партнерство', price_from: 150_000, price_to: 320_000, duration_days: 30 },
      { name: 'Совместная кампания', price_from: 90_000, price_to: 180_000, duration_days: 14 }
    ]
  },
  {
    company_name: 'CloudPeak',
    contact_email: 'contact@cloudpeak.io',
    password: 'password123',
    level: :global,
    partner_type: :owner,
    verified: true,
    active: true,
    rating: 4.9,
    collaboration_budget: 500_000,
    website: 'https://cloudpeak.io',
    inn: '5408000008',
    contact_phone: '+7 (999) 100-00-08',
    telegram_username: '@cloudpeakio',
    niche_names: ['IT-компания', 'Стартап', 'Маркетплейс'],
    location: novosibirsk,
    kpi: { average_check: 320_000, nps_score: 91, deal_cycle_days: 35, monthly_clients: 18, conversion_rate: 7.8 },
    services: [
      { name: 'Продуктовая разработка', price_from: 250_000, price_to: 800_000, duration_days: 45 },
      { name: 'Запуск MVP', price_from: 180_000, price_to: 420_000, duration_days: 30 }
    ]
  },
  {
    company_name: 'StyleLoop',
    contact_email: 'brand@styleloop.fashion',
    password: 'password123',
    level: :global,
    partner_type: :marketing,
    verified: true,
    active: true,
    rating: 4.6,
    collaboration_budget: 220_000,
    website: 'https://styleloop.fashion',
    inn: '7810000009',
    contact_phone: '+7 (999) 100-00-09',
    telegram_username: '@styleloop',
    niche_names: ['Бренд одежды', 'Стилист', 'Модельное агентство'],
    location: spb,
    kpi: { average_check: 58_000, nps_score: 84, deal_cycle_days: 20, monthly_clients: 84, conversion_rate: 13.2 },
    services: [
      { name: 'Капсульная коллекция', price_from: 140_000, price_to: 280_000, duration_days: 40 },
      { name: 'Fashion-campaign', price_from: 80_000, price_to: 160_000, duration_days: 14 }
    ]
  },
  {
    company_name: 'CollabWorks Agency',
    contact_email: 'studio@collabworks.agency',
    password: 'password123',
    level: :city,
    partner_type: :marketing,
    verified: true,
    active: true,
    rating: 4.7,
    collaboration_budget: 150_000,
    website: 'https://collabworks.agency',
    inn: '2309000010',
    contact_phone: '+7 (999) 100-00-10',
    telegram_username: '@collabworks',
    niche_names: ['Копирайтер', 'SMM-специалист', 'Веб-дизайнер'],
    location: krasnodar,
    kpi: { average_check: 36_000, nps_score: 89, deal_cycle_days: 12, monthly_clients: 38, conversion_rate: 15.7 },
    services: [
      { name: 'Контент-стратегия', price_from: 60_000, price_to: 110_000, duration_days: 10 },
      { name: 'Запуск кросс-промо', price_from: 45_000, price_to: 95_000, duration_days: 7 }
    ]
  }
]

partner_seeds.each do |seed|
  partner = Partner.find_or_create_by!(contact_email: seed[:contact_email]) do |record|
    record.company_name = seed[:company_name]
    record.password = seed[:password]
    record.password_confirmation = seed[:password]
    record.level = seed[:level]
    record.partner_type = seed[:partner_type]
    record.verified = seed[:verified]
    record.active = seed[:active]
    record.rating = seed[:rating]
    record.collaboration_budget = seed[:collaboration_budget]
    record.website = seed[:website]
    record.inn = seed[:inn]
    record.contact_phone = seed[:contact_phone]
    record.telegram_username = seed[:telegram_username]
    record.chips_count = 0
    record.total_collaborations_count = 0
    record.completed_collaborations_count = 0
  end

  seed[:niche_names].each_with_index do |niche_name, index|
    niche = Niche.find_by(name: niche_name)
    next unless niche

    partner.partner_niches.find_or_create_by!(niche: niche) do |partner_niche|
      partner_niche.primary = index.zero?
    end
  end

  if seed[:location]
    partner.partner_locations.find_or_create_by!(location: seed[:location]) do |partner_location|
      partner_location.primary = true
    end
  end

  partner.partner_kpis.find_or_create_by!(recorded_at: Time.current.beginning_of_day) do |kpi|
    kpi.average_check = seed[:kpi][:average_check]
    kpi.nps_score = seed[:kpi][:nps_score]
    kpi.deal_cycle_days = seed[:kpi][:deal_cycle_days]
    kpi.monthly_clients = seed[:kpi][:monthly_clients]
    kpi.conversion_rate = seed[:kpi][:conversion_rate]
  end

  seed[:services].each do |service_seed|
    partner.services.find_or_create_by!(name: service_seed[:name]) do |service|
      service.niche = partner.primary_niche
      service.price_from = service_seed[:price_from]
      service.price_to = service_seed[:price_to]
      service.duration_days = service_seed[:duration_days]
      service.active = true
    end
  end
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
  { name: 'Обмен карточками на глобальном уровне', type: 'swap_card', desc: 'Обменяйтесь карточками с другим игроком перед глобальной идеей' },
  { name: 'Удвоение фишек', type: 'double_chips', desc: 'Удвоение фишек за этот ход' },
  { name: 'Удвоение фишек на финише', type: 'double_chips', desc: 'Удвоение фишек за сильную идею в финальной части поля' },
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
