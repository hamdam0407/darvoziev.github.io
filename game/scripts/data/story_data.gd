class_name StoryData
## Данные игры: этапы сюжета, персонажи, предметы, задания, навыки, концовки.
## Тексты сцен — в data/story/*.txt. Как менять — docs/EDITING.md.

const NAMES := {vera = "Вера", ilmar = "Ильмар", severin = "Северин", kassia = "Кассия", dan = "Дан", agata = "Агата", rita = "Рита", tihon = "Тихон Савич", gromov = "Громов", pavel = "Павел", mistress = "Хозяйка", townm = "Горожанин", townf = "Горожанка", note = "", think = "Вера",
	neira = "Нейра", nulla = "Нулевая", proc = "Прокуратор", king = "Король Альдрик", root = "Праматерь Корней", zero = "Образец Ноль", icel = "Хранитель Стужи", laval = "Пожиратель Солнца", sun = "Сын Полудня", bran = "Бран", yara = "Яра", kai = "Кай", orvin = "Орвин", astra = "Астра-7", eon = "Эон"}

const ITEMS := {
	letter = {name = "Письмо бабушки", icon = "✉", text = "«Верочка. Если читаешь — значит, я не успела сказать сама. Не снимай подвеску. Не верь тому, кто не отбрасывает пара изо рта. И не ходи в лес, когда он молчит. Твоя Софья»."},
	pendant = {name = "Подвеска Светланы", icon = "◈", text = "Серебряный круг с голубым камнем. Теплеет, когда рядом ложь или Мгла."},
	dagger = {name = "Кинжал Лесницких", icon = "†", text = "Серебро и рябина. На клинке — клеймо 1612 года. Оружие Хранительниц."},
	lantern = {name = "Фонарь", icon = "☼", text = "Старый железнодорожный фонарь. Светит сам, когда темно."},
	tea = {name = "Чай с чабрецом", icon = "☕", text = "Горячий термос. Восстанавливает 35 здоровья.", heal = 35.0},
	herb = {name = "Лунник", icon = "❀", text = "Голубоватый цветок, растёт на краю Мглы. Восстанавливает 20 здоровья. Нужен знахарям.", heal = 20.0},
	gear = {name = "Латунная шестерня", icon = "✺", text = "Деталь старинного механизма. Ильмар узнает её на ощупь."},
	page = {name = "Страница дневника Морены", icon = "❧", text = "Вырванный лист. Почерк острый, чернила рыжие. Соберите не меньше пяти, чтобы понять, что случилось на самом деле."},
	amber = {name = "Янтарная бусина", icon = "●", text = "Тёплая, как живая. Внутри — волчий волос."},
	coffee = {name = "Термос с кофе", icon = "☕", text = "Для Тихона Савича. С корицей, без сахара."},
	bag = {name = "Сумка почтальона", icon = "✉", text = "Письма сухие, хотя неделю шёл дождь. Замок покрыт инеем изнутри."},
	diary = {name = "Дневник Софьи", icon = "❧", text = "Тетрадь бабушки. На последней странице — чертёж печати и три имени: Агния, Морена, Светлана."},
	key = {name = "Ледяной ключ", icon = "⚷", text = "Не тает в ладони. Открывает дорогу к Источнику."},
	charm = {name = "Волчий оберег", icon = "✦", text = "Две бусины на кожаном шнуре. Подарок Дана: «чтобы лес знал, что ты своя»."},
	watch = {name = "Карманные часы Ильмара", icon = "◷", text = "Стояли с 1897 года. Теперь идут."},
}

const SKILLS := {
	vital = {name = "Стойкость", text = "+35 к здоровью", need = ""}, ward = {name = "Оберег", text = "Урон по Вере меньше на 20%", need = "vital"}, drain = {name = "Второе дыхание", text = "Каждое попадание лечит 2 здоровья", need = "ward"},
	blade = {name = "Серебряный клинок", text = "+25% к урону", need = ""}, crit = {name = "Точный удар", text = "Критический шанс 22%", need = "blade"}, agile = {name = "Лёгкий шаг", text = "Быстрее удары и восстановление сил", need = "crit"},
	light2 = {name = "Яркий свет", text = "Свет сильнее на 40% и шире", need = ""}, light3 = {name = "Неугасимая", text = "Свет перезаряжается за 6 секунд", need = "light2"}, shadow = {name = "Тень и свет", text = "Уклонение дольше защищает", need = "light3"},
}

const QUESTS := {
	pages = {name = "Голос Морены", xp = 120, text = "Собрать страницы дневника основательницы клана (нужно не меньше 5).", item = "page", need = 5},
	coffee = {name = "Кофе для сторожа", xp = 50, text = "Отнести термос от Павла Тихону Савичу в школу.", loc = "school"},
	clock = {name = "Остановленное время", xp = 90, text = "Найти 3 шестерни и отнести Ильмару в мастерскую. Одна у колодца в парке, одна за кафе «Маяк», одна у кострища в лесу, одна в школьном коридоре.", item = "gear", need = 3, loc = "workshop"},
	patrol = {name = "Ночной дозор", xp = 100, text = "Уничтожить 6 порождений Мглы в лесу и доложить Громову.", need = 6, loc = "town"},
	herbs = {name = "Лунник для Агаты", xp = 90, text = "Собрать 5 цветков лунника и отнести Агате в Волчий Лог.", item = "herb", need = 5, loc = "camp"},
	amber = {name = "Бусины матери", xp = 90, text = "Найти 2 янтарные бусины и вернуть Дану. Он искал их у хижины в лесу и у ящиков в Логе.", item = "amber", need = 2, loc = "camp"},
}

const CHAPTERS := ["", "Дождь", "Холодные руки", "Волчья тропа", "Запретный снег", "Источник"]

## Этапы. kind: auto — сцена при входе; talk — разговор; reach — дойти до точки; use — объект; collect — несколько точек; mirrors — головоломка.
const STAGES := [
	{id = "c1_arrive", chapter = 1, text = "Добраться до Мглинска", loc = "town", kind = "auto", scene = "c1_arrive", env = "dusk_rain"},
	{id = "c1_home", chapter = 1, text = "Дойти до дома бабушки", loc = "home", kind = "auto", scene = "c1_home", env = "dusk_rain"},
	{id = "c1_desk", chapter = 1, text = "Осмотреть бабушкин стол", loc = "home", kind = "use", at = "desk", label = "Открыть ящик стола", scene = "c1_desk", env = "dusk_rain"},
	{id = "c1_tihon", chapter = 1, text = "Представиться сторожу в школе", loc = "school", kind = "talk", who = "tihon", at = "tihon", scene = "c1_tihon", env = "day"},
	{id = "c1_rita", chapter = 1, text = "Найти Риту Соколову в классе", loc = "school", kind = "talk", who = "rita", at = "rita", scene = "c1_rita", env = "day"},
	{id = "c1_library", chapter = 1, text = "Заглянуть в школьную библиотеку", loc = "school", kind = "reach", at = "library", scene = "c1_library", env = "day"},
	{id = "c1_cafe", chapter = 1, text = "Встретиться с Ритой в кафе «Маяк»", loc = "cafe", kind = "auto", scene = "c1_cafe", env = "dusk"},
	{id = "c1_bag", chapter = 1, text = "Найти следы почтальона в лесу", loc = "forest", kind = "reach", at = "bag", scene = "c1_bag", env = "night_rain"},
	{id = "c2_workshop", chapter = 2, text = "Поговорить с Ильмаром в часовой мастерской", loc = "workshop", kind = "talk", who = "ilmar", at = "ilmar", scene = "c2_workshop", env = "day_rain"},
	{id = "c2_clues", chapter = 2, text = "Найти три знака", loc = "town", kind = "collect", env = "day_rain", scene = "c2_clues_done", points = [
		{loc = "town", at = "claws", label = "Осмотреть царапины у памятника", scene = "c2_clue_claws"},
		{loc = "town", at = "graves", label = "Осмотреть старые могилы", scene = "c2_clue_graves"},
		{loc = "school", at = "archive", label = "Открыть архивный шкаф", scene = "c2_clue_archive"}]},
	{id = "c2_legend", chapter = 2, text = "Показать находки Рите в библиотеке", loc = "school", kind = "talk", who = "rita", at = "ilmar_b", scene = "c2_legend", env = "dusk"},
	{id = "c2_cliff", chapter = 2, text = "Подняться на Скалу Трёх Сестёр", loc = "forest", kind = "reach", at = "cliff", scene = "c2_cliff", env = "night"},
	{id = "c2_manor", chapter = 2, text = "Прийти в особняк Аргаст", loc = "manor_hall", kind = "auto", scene = "c2_manor", env = "night"},
	{id = "c3_camp", chapter = 3, text = "Найти Волчий Лог и старейшину Агату", loc = "camp", kind = "talk", who = "agata", at = "agata", scene = "c3_camp", env = "dusk"},
	{id = "c3_totems", chapter = 3, text = "Зажечь три тотема в лесу", loc = "forest", kind = "collect", env = "dusk", scene = "c3_totems_done", points = [
		{loc = "forest", at = "totem1", label = "Коснуться тотема Гнева", scene = "c3_totem1"},
		{loc = "forest", at = "totem2", label = "Коснуться тотема Горя", scene = "c3_totem2"},
		{loc = "forest", at = "totem3", label = "Коснуться тотема Дома", scene = "c3_totem3"}]},
	{id = "c3_dan", chapter = 3, text = "Найти Дана на краю Лога", loc = "camp", kind = "reach", at = "edge", scene = "c3_dan", env = "night"},
	{id = "c3_kassia", chapter = 3, text = "Вернуться к костру стаи", loc = "camp", kind = "reach", at = "arena", scene = "c3_kassia", env = "night"},
	{id = "c3_diary", chapter = 3, text = "Решить судьбу дневника у стоячих камней", loc = "forest", kind = "reach", at = "stones", scene = "c3_diary", env = "night"},
	{id = "c4_snow", chapter = 4, text = "Узнать у Павла, что происходит", loc = "cafe", kind = "talk", who = "pavel", at = "pavel", scene = "c4_snow", env = "snow_day"},
	{id = "c4_school", chapter = 4, text = "Найти Риту в тёмной школе", loc = "school", kind = "reach", at = "hall_e", scene = "c4_school", env = "snow_night"},
	{id = "c4_choice", chapter = 4, text = "Решить, где провести вечер", loc = "home", kind = "use", at = "desk", label = "Прочесть два приглашения", scene = "c4_choice", env = "snow_day"},
	{id = "c4_ball", chapter = 4, text = "Прийти на Зимний бал в особняк", loc = "manor_hall", kind = "auto", scene = "c4_ball", env = "snow_night"},
	{id = "c4_fire", chapter = 4, text = "Прийти к большому костру в Волчий Лог", loc = "camp", kind = "reach", at = "fire", scene = "c4_fire", env = "snow_night"},
	{id = "c4_severin", chapter = 4, text = "Остановить Северина в зале клана", loc = "manor_hall", kind = "reach", at = "center", scene = "c4_severin", env = "snow_night"},
	{id = "c5_gather", chapter = 5, text = "Собрать союзников у памятника", loc = "town", kind = "reach", at = "plaza", scene = "c5_gather", env = "mist"},
	{id = "c5_mine", chapter = 5, text = "Пробиться ко входу в старую шахту", loc = "forest", kind = "reach", at = "mine", scene = "c5_mine", env = "mist"},
	{id = "c5_hall", chapter = 5, text = "Спуститься к Источнику", loc = "sanctum", kind = "reach", at = "hall", scene = "c5_hall", env = "mist"},
	{id = "c5_mirrors", chapter = 5, text = "Повернуть зеркала: направить луч к Источнику", loc = "sanctum", kind = "mirrors", at = "m1", scene = "c5_mirrors_done", env = "mist"},
	{id = "c5_boss", chapter = 5, text = "Встретить Хозяйку Мглы", loc = "sanctum", kind = "reach", at = "center", scene = "c5_boss", env = "mist"},
	{id = "c5_final", chapter = 5, text = "Решить судьбу Мглинска", loc = "sanctum", kind = "auto", scene = "c5_final", env = "mist"},
	{id = "end", chapter = 5, text = "История завершена", loc = "", kind = "none", scene = "", env = "dawn"},
]

## Обычное расписание жителей. from/to — id этапов включительно; cond — условие.
const CAST := [
	{id = "rita", loc = "town", at = "rita_bus", scene = "amb_rita", from = "c1_home", to = "c1_desk"},
	{id = "tihon", loc = "school", at = "tihon", scene = "amb_tihon", from = "c1_rita", to = "c4_snow"},
	{id = "rita", loc = "school", at = "rita", scene = "amb_rita", from = "c1_library", to = "c1_library"},
	{id = "rita", loc = "school", at = "rita", scene = "amb_rita", from = "c2_workshop", to = "c2_clues"},
	{id = "rita", loc = "school", at = "rita", scene = "amb_rita", from = "c2_cliff", to = "c3_diary"},
	{id = "rita", loc = "home", at = "sofa", scene = "amb_rita", from = "c4_choice", to = "c5_gather", anim = "idle"},
	{id = "pavel", loc = "cafe", at = "pavel", scene = "amb_pavel", from = "c1_home", to = "c5_mine"},
	{id = "gromov", loc = "town", at = "police", scene = "amb_gromov", from = "c1_home", to = "c1_library", anim = "crossed"},
	{id = "gromov", loc = "town", at = "police", scene = "amb_gromov", from = "c2_workshop", to = "c4_severin", anim = "crossed"},
	{id = "ilmar", loc = "workshop", at = "ilmar", scene = "amb_ilmar", from = "c2_clues", to = "c2_legend"},
	{id = "ilmar", loc = "workshop", at = "ilmar", scene = "amb_ilmar", from = "c3_camp", to = "c4_choice"},
	{id = "dan", loc = "forest", at = "cabin", scene = "amb_dan", from = "c2_workshop", to = "c2_legend", anim = "crossed"},
	{id = "dan", loc = "camp", at = "dan", scene = "amb_dan", from = "c3_totems", to = "c3_totems", anim = "crossed"},
	{id = "dan", loc = "camp", at = "dan", scene = "amb_dan", from = "c4_snow", to = "c4_choice", anim = "crossed"},
	{id = "agata", loc = "camp", at = "agata", scene = "amb_agata", from = "c3_totems", to = "c4_severin"},
	{id = "tihon", loc = "town", at = "walk_b", scene = "amb_tihon", from = "c4_school", to = "c4_severin"},
	{id = "townm", loc = "town", at = "walk_a", scene = "amb_townm", wander = 5.0, from = "c1_home", to = "c4_severin"},
	{id = "townf", loc = "town", at = "books", scene = "amb_townf", wander = 3.0, from = "c1_home", to = "c4_severin"},
	{id = "townf", loc = "cafe", at = "table", scene = "amb_cafe", from = "c1_home", to = "c4_severin", anim = "idle"},
	{id = "townm", loc = "camp", at = "pack1", scene = "amb_pack", from = "c3_camp", to = "c4_severin", anim = "crossed"},
]

## Свободные враги: появляются в тёмных этапах вне сюжетных сцен.
const ROAM := {
	forest = [["shade", -26, 8], ["stalker", -12, 14], ["shade", -3, -26], ["caller", -10, -44], ["wolf", 50, 6], ["wolf", 53, 9], ["shade", 5, 34], ["stalker", 0, 46], ["shade", 20, -46]],
	manor = [["shade", 26, 16], ["stalker", -20, 16]],
}

const LINKS := {town = ["forest", "manor", "home", "school", "cafe", "workshop"], forest = ["town", "camp", "sanctum"], camp = ["forest"], manor = ["town", "manor_hall"], home = ["town"], school = ["town"], cafe = ["town"], workshop = ["town"], manor_hall = ["manor"], sanctum = ["forest"]}
const PLACES := {town = "Мглинск", forest = "Мглистый лес", camp = "Волчий Лог", manor = "Особняк Аргаст", home = "Дом бабушки", school = "Школа", cafe = "Кафе «Маяк»", workshop = "Часовая мастерская", manor_hall = "Зал клана Инея", sanctum = "Источник"}
const MAP_POS := {town = Vector2(.50, .55), forest = Vector2(.27, .42), camp = Vector2(.10, .24), manor = Vector2(.76, .36), home = Vector2(.40, .76), school = Vector2(.50, .30), cafe = Vector2(.37, .60), workshop = Vector2(.65, .64), manor_hall = Vector2(.90, .20), sanctum = Vector2(.24, .78)}

const ENDINGS := {
	dawn = {name = "Рассвет", text = "Ты назвала Морену по имени — и четыреста лет обиды растаяли, как лёд в ладонях. Иней вернулся в кровь теплом, Пепел — в души покоем. Над Мглинском впервые взошло солнце, которое не нужно было заслуживать.", hint = "Собрать не меньше пяти страниц и понять Морену.", env = "dawn"},
	frost = {name = "Иней", text = "Ты разделила с Ильмаром его зиму. Время больше не гонится за тобой — оно идёт рядом, в такт его часам. Город спит спокойно: в самые тёмные ночи по его крышам проходят двое.", hint = "Полюбить Ильмара и остаться с ним.", env = "snow_night"},
	ash = {name = "Пепел", text = "Ты выбрала тепло, которое обжигает. Лес принял тебя, и стая поёт твоё имя. Когда луна встаёт над Логом, два следа рядом уходят в чащу — человеческий и волчий.", hint = "Полюбить Дана и остаться с ним.", env = "dusk"},
	keeper = {name = "Хранительница", text = "Ты стала четвёртой печатью. Люди забудут, почему в окне старого дома всегда горит свет. Но заблудившиеся будут выходить на него — год за годом, век за веком.", hint = "Стать новой печатью.", env = "night"},
	night = {name = "Долгая ночь", text = "Ты взяла протянутую руку, и Мгла укрыла город, как снег укрывает поле. Никто не умер. Никто не проснулся. А ты наконец перестала быть одна.", hint = "Принять руку Хозяйки.", env = "mist"},
}

static func stage_index(id: String) -> int:
	for i in STAGES.size(): if STAGES[i].id == id: return i
	return -1
