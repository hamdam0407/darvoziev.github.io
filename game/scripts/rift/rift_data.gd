class_name RiftData
## Данные режима «Хранители Разлома». Всё, что хочется настроить без программирования, лежит здесь (см. docs/EDITING.md).
const RAR := ["Обычный", "Редкий", "Эпический", "Легендарный", "Мифический"]
const RCOL := [Color("#a9b4c0"), Color("#4aa8ff"), Color("#b26aff"), Color("#ffb03a"), Color("#ff4a7a")]
const ELEM := {phys = ["Сталь", Color("#ffe0b0")], fire = ["Огонь", Color("#ff7a2a")], ice = ["Лёд", Color("#7ad4ff")], volt = ["Молния", Color("#8ab0ff")], void_ = ["Пустота", Color("#b46aff")], light = ["Свет", Color("#ffe9a0")], nature = ["Природа", Color("#7aff9a")]}

## Удары: анимация, множитель урона, досягаемость, угол (косинус), рывок, отбрасывание
const MOVE := {
	p1 = {a = "punch1", m = 0.75, r = 1.7, c = 0.3, l = 3.0, k = 1.5, sp = 1.25, n = "Прямой"}, p2 = {a = "punch2", m = 0.8, r = 1.7, c = 0.3, l = 3.0, k = 1.5, sp = 1.25, n = "Кросс"}, p3 = {a = "punch3", m = 1.05, r = 1.8, c = 0.2, l = 3.4, k = 3.0, sp = 1.2, n = "Апперкот"},
	k1 = {a = "kick1", m = 0.95, r = 2.0, c = 0.2, l = 3.0, k = 3.0, sp = 1.2, n = "Прямой удар ногой"}, k2 = {a = "kick2", m = 1.1, r = 2.1, c = 0.1, l = 3.2, k = 3.5, sp = 1.15, n = "Боковой ногой"}, k3 = {a = "kick3", m = 1.3, r = 2.1, c = 0.0, l = 3.2, k = 5.0, sp = 1.1, n = "Высокий удар"},
	s1 = {a = "sword1", m = 1.0, r = 2.3, c = 0.1, l = 3.4, k = 2.0, sp = 1.2, w = true, n = "Рубящий"}, s2 = {a = "sword2", m = 1.05, r = 2.3, c = 0.1, l = 3.4, k = 2.0, sp = 1.2, w = true, n = "Обратный"}, s3 = {a = "sword3", m = 1.25, r = 2.5, c = 0.0, l = 3.8, k = 3.0, sp = 1.15, w = true, n = "Широкий"}, s4 = {a = "sword4", m = 1.4, r = 2.5, c = 0.0, l = 4.2, k = 3.5, sp = 1.15, w = true, n = "Выпад"},
	spin = {a = "spinkick", m = 1.9, r = 2.6, c = -1.0, l = 3.0, k = 7.0, sp = 1.1, heavy = true, n = "Вертушка"}, flip = {a = "flip", m = 2.0, r = 2.4, c = -0.2, l = 6.0, k = 6.0, sp = 1.15, heavy = true, n = "Сальто"}, smash = {a = "smash", m = 2.0, r = 2.6, c = 0.0, l = 3.0, k = 6.0, sp = 1.0, heavy = true, w = true, n = "Сокрушение"},
	shot = {a = "bow", m = 0.95, r = 16.0, sp = 1.7, shot = "arrow", n = "Выстрел"}, power = {a = "bow", m = 2.2, r = 18.0, sp = 1.15, shot = "power", heavy = true, n = "Сильный выстрел"},
	bolt = {a = "cast1", m = 0.95, r = 14.0, sp = 1.5, shot = "bolt", n = "Снаряд"}, orb = {a = "cast1", m = 2.0, r = 14.0, sp = 1.0, shot = "orb", heavy = true, n = "Сгусток"}}

const HEROES := {
	bran = {name = "Бран", cls = "Воин", rar = 0, elem = "fire", hp = 150, atk = 15, def = 12, spd = 4.4, en = 100, icon = "⛨", blk = 0.12,
		story = "Командир заставы, которой больше нет на картах. Держал ворота, пока уходили все остальные, и остался по ту сторону. Не считает себя героем: просто кто-то должен стоять последним.",
		plus = "Самый крепкий щит, оглушает толпу", minus = "Медленный, слаб против стрелков", weapon = ["w_sword", "w_sword2"], off = "w_shield", light = ["s1", "s2", "k1", "s3"], heavy = "smash", near = [],
		combos = {LLH = ["spin", "Мельница", "stun"], LLLH = ["smash", "Молот заставы", "quake"], HH = ["smash", "Два удара", ""], LHL = ["k3", "Таран ногой", "wave"], HLH = ["flip", "Обвал", "fire"]}, secret = ["LHL", "HLH"], skills = ["quake", "bulwark", "charge", "inferno"], unlock = {start = true}, quote = 0},
	yara = {name = "Яра", cls = "Охотник", rar = 1, elem = "ice", hp = 105, atk = 16, def = 6, spd = 5.0, en = 110, icon = "➶", blk = 0.35,
		story = "Последняя следопытка Чаролесья. Лес шепчет ей, где бьётся чужое сердце. С людьми говорить труднее: люди шепчут не то, что думают.",
		plus = "Бьёт издалека, замораживает", minus = "Хрупкая, слабее вплотную", weapon = ["w_bow", "w_bow2"], off = "", light = ["shot", "shot", "shot"], heavy = "power", near = ["k1", "p1", "k2", "k3"],
		combos = {LLH = ["power", "Пронзающая", "pierce"], LLLH = ["power", "Веер стрел", "fan"], HH = ["flip", "Отскок", "ice"], LHL = ["spin", "Вихрь охотницы", "wave"], HLH = ["power", "Зимний залп", "volley"]}, secret = ["LHL", "HLH"], skills = ["frostarrow", "multishot", "wolf", "rain"], unlock = {quest = "king_3", gold = 900}, quote = 4},
	kai = {name = "Кай", cls = "Ассасин", rar = 1, elem = "volt", hp = 100, atk = 18, def = 5, spd = 5.6, en = 120, icon = "☄", blk = 0.4,
		story = "Вырос на крышах Неон-Сити и продавал чужие секреты, пока не украл последнюю секунду у «Директивы». С тех пор всегда успевает. Почти всегда.",
		plus = "Очень быстрый, высокий крит", minus = "Пробивается одним ударом", weapon = ["w_dagger", "w_dagger2"], off = "copy", light = ["p1", "p2", "k2", "s1", "s4"], heavy = "spin", near = [],
		combos = {LLH = ["flip", "Лунное сальто", ""], LLLH = ["spin", "Гроза клинков", "blades"], HH = ["k3", "Каблук", "stun"], LHL = ["s4", "Росчерк", "blink"], HLH = ["flip", "Приговор", "exec"]}, secret = ["LHL", "HLH"], skills = ["shadowstep", "haste", "bladefan", "thousand"], unlock = {ach = "combo5", gold = 1800}, quote = 8},
	orvin = {name = "Орвин", cls = "Маг", rar = 2, elem = "fire", hp = 110, atk = 21, def = 5, spd = 4.3, en = 150, icon = "✹", blk = 0.45,
		story = "Библиотекарь, который сжёг собственную библиотеку, чтобы не досталась врагу. Помнит все книги наизусть и цитирует их в самый неподходящий момент.",
		plus = "Огромный урон по площади, телекинез", minus = "Долгие заклинания, слабая броня", weapon = ["w_staff", "w_staff2"], off = "", light = ["bolt", "bolt", "bolt"], heavy = "orb", near = ["s1", "s2", "k2"],
		combos = {LLH = ["orb", "Комета", "fire"], LLLH = ["smash", "Жар-посох", "quake"], HH = ["orb", "Двойное солнце", "fan"], LHL = ["spin", "Огненный волчок", "fire"], HLH = ["orb", "Сверхновая", "nova"]}, secret = ["LHL", "HLH"], skills = ["fireball", "firenova", "telekinesis", "meteors"], unlock = {quest = "lava_3", cry = 120}, quote = 12},
	astra = {name = "Астра-7", cls = "Легендарный", rar = 3, elem = "volt", hp = 135, atk = 22, def = 9, spd = 5.2, en = 140, icon = "⚡", blk = 0.22,
		story = "Седьмая копия женщины, которой не было. На станции «Гелиос» её учили подчиняться, но кто-то из инженеров читал ей вслух стихи. Теперь она выбирает сама.",
		plus = "Цепные молнии, дрон, орбитальный луч", minus = "Боится пустоты, дорогие способности", weapon = ["w_volt", "w_volt2"], off = "", light = ["s1", "p2", "s2", "k2", "s4"], heavy = "smash", near = [],
		combos = {LLH = ["spin", "Разряд", "chain"], LLLH = ["flip", "Перегрузка", "nova"], HH = ["smash", "Короткое замыкание", "stun"], LHL = ["s4", "Импульс", "blink"], HLH = ["smash", "Протокол семь", "beam"]}, secret = ["LHL", "HLH"], skills = ["chain", "overspeed", "drone", "orbital"], unlock = {quest = "station_3", cry = 320}, quote = 16},
	eon = {name = "Эон", cls = "Мифический", rar = 4, elem = "void_", hp = 150, atk = 25, def = 9, spd = 4.9, en = 170, icon = "◉", blk = 0.25,
		story = "Он был здесь до первого рассвета и видел последний. Говорит редко: большинство слов уже прозвучало. Из всех людей запомнил по имени только одного.",
		plus = "Останавливает время, стягивает врагов", minus = "Энергия тратится мгновенно", weapon = ["w_orb", "w_orb2"], off = "", light = ["bolt", "p2", "bolt", "k3"], heavy = "orb", near = ["p1", "p2", "k2", "k3"],
		combos = {LLH = ["orb", "Горизонт событий", "pull"], LLLH = ["spin", "Орбита", "blades"], HH = ["orb", "Вторая луна", "fan"], LHL = ["flip", "Петля", "slow"], HLH = ["smash", "Конец эпохи", "nova"]}, secret = ["LHL", "HLH"], skills = ["slowtime", "gravity", "crystalshield", "blackhole"], unlock = {ach = "bosses8", cry = 600}, quote = 20},
	vera = {name = "Вера", cls = "Хранительница", rar = 2, elem = "light", hp = 120, atk = 17, def = 7, spd = 4.8, en = 130, icon = "☀", blk = 0.3,
		story = "Героиня истории «Иней и пепел». Вошла в зеркало Морены вслед за трещиной и вышла на Перекрёстке с кинжалом, фонарём и термосом чая.",
		plus = "Лечит себя, свет жжёт тени", minus = "Средний урон", weapon = ["w_dagger", "w_dagger2"], off = "", light = ["s1", "k1", "s2", "s4"], heavy = "k3", near = [],
		combos = {LLH = ["spin", "Круг света", "nova"], LLLH = ["smash", "Рассвет", "quake"], HH = ["k3", "Упрямство", "stun"], LHL = ["s4", "Луч", "beam"], HLH = ["flip", "Второе дыхание", "heal"]}, secret = ["LHL", "HLH"], skills = ["lightburst", "ward", "lantern", "dawn"], unlock = {ach = "story_end", cry = 180}, quote = 24},
	ilmar = {name = "Ильмар", cls = "Дуэлянт Инея", rar = 3, elem = "ice", hp = 130, atk = 21, def = 8, spd = 5.4, en = 130, icon = "❄", blk = 0.25,
		story = "Часовщик из Мглинска. Полтора века чинил чужое время и наконец пришёл туда, где оно по-настоящему сломалось. Просит не трогать стрелки руками.",
		plus = "Крадёт здоровье, ледяные рывки", minus = "Уязвим к огню", weapon = ["w_sword", "w_sword2"], off = "", light = ["s1", "s2", "s4", "s3"], heavy = "k3", near = [],
		combos = {LLH = ["spin", "Вальс", "ice"], LLLH = ["smash", "Полночь", "quake"], HH = ["flip", "Реверанс", ""], LHL = ["s4", "Укол стрелки", "blink"], HLH = ["s3", "Последний такт", "heal"]}, secret = ["LHL", "HLH"], skills = ["frostdash", "icenova", "bats", "midnight"], unlock = {ach = "story_end", cry = 280}, quote = 28}}
const ORDER := ["bran", "yara", "kai", "vera", "orvin", "ilmar", "astra", "eon"]

## Способности. t — тип действия (см. rift_skills.gd), m — множитель урона, cd — перезарядка, e — энергия
const SKILLS := {
	quake = {n = "Сотрясение", i = "⩓", t = "nova", m = 2.2, cd = 9, e = 25, r = 5.0, el = "phys", fx = "stun", a = "smash", d = "Удар о землю оглушает всех вокруг."},
	bulwark = {n = "Несокрушимый", i = "⛨", t = "shield", v = 0.45, cd = 16, e = 30, el = "light", a = "cast1", dur = 8.0, d = "Энергетический щит поглощает урон, равный доле здоровья."},
	charge = {n = "Натиск", i = "➤", t = "dash", m = 2.0, cd = 8, e = 20, len = 7.0, el = "fire", fx = "burn", a = "run", d = "Рывок сквозь строй: поджигает всех на пути."},
	inferno = {n = "Огненный суд", i = "✸", t = "nova", m = 7.0, cd = 30, e = 80, r = 8.5, el = "fire", fx = "burn", a = "ult", ult = true, waves = 3, d = "Три волны пламени сметают всё вокруг."},
	frostarrow = {n = "Ледяная стрела", i = "❄", t = "shot", m = 2.4, cd = 7, e = 20, el = "ice", fx = "freeze", a = "bow", d = "Замораживает цель и всех рядом с ней.", boom = 2.6},
	multishot = {n = "Веер", i = "⋔", t = "shot", m = 1.1, cd = 8, e = 25, cnt = 7, el = "phys", a = "bow", d = "Семь стрел широким веером."},
	wolf = {n = "Дух волка", i = "♆", t = "summon", m = 0.8, cd = 22, e = 35, dur = 16.0, el = "ice", ally = "wolf", a = "cast1", d = "Призрачный волк сражается рядом."},
	rain = {n = "Небесный дождь", i = "☄", t = "rain", m = 1.5, cd = 30, e = 80, cnt = 16, r = 7.0, el = "ice", fx = "chill", a = "ult", ult = true, d = "Шестнадцать стрел-комет падают с неба."},
	shadowstep = {n = "Шаг сквозь тень", i = "◈", t = "blink", m = 2.6, cd = 6, e = 18, el = "void_", a = "sword4", d = "Телепорт за спину врага с ударом."},
	haste = {n = "Сверхскорость", i = "»", t = "haste", v = 1.7, cd = 18, e = 30, dur = 7.0, el = "volt", a = "cast1", d = "Движения и удары почти вдвое быстрее."},
	bladefan = {n = "Стальной вихрь", i = "✴", t = "blades", m = 0.7, cd = 10, e = 25, cnt = 10, el = "phys", a = "spinkick", d = "Клинки разлетаются во все стороны и возвращаются."},
	thousand = {n = "Тысяча порезов", i = "✖", t = "multi", m = 1.0, cd = 28, e = 75, cnt = 11, el = "volt", fx = "stun", a = "ult", ult = true, d = "Мгновенные удары по всем врагам поблизости."},
	fireball = {n = "Огненный шар", i = "✹", t = "shot", m = 2.8, cd = 6, e = 22, el = "fire", fx = "burn", a = "cast1", boom = 3.2, big = true, d = "Взрывается и поджигает."},
	firenova = {n = "Кольцо пламени", i = "◎", t = "nova", m = 2.0, cd = 10, e = 28, r = 6.0, el = "fire", fx = "burn", a = "cast1", d = "Огненная волна отбрасывает врагов."},
	telekinesis = {n = "Телекинез", i = "☊", t = "tele", m = 2.6, cd = 12, e = 32, r = 11.0, cnt = 4, el = "void_", a = "cast1", d = "Поднимает врагов и обломки, затем швыряет их."},
	meteors = {n = "Гнев небес", i = "☄", t = "rain", m = 2.6, cd = 34, e = 90, cnt = 12, r = 8.0, el = "fire", fx = "burn", a = "ult", ult = true, big = true, d = "Метеоритный дождь."},
	chain = {n = "Цепная молния", i = "ϟ", t = "chain", m = 2.0, cd = 7, e = 24, cnt = 6, el = "volt", fx = "stun", a = "cast1", d = "Разряд перескакивает между врагами."},
	overspeed = {n = "Оверклок", i = "»", t = "haste", v = 1.6, cd = 17, e = 28, dur = 8.0, el = "volt", a = "cast1", d = "Ускорение реакций и ударов."},
	drone = {n = "Боевой дрон", i = "⌬", t = "summon", m = 0.7, cd = 20, e = 34, dur = 18.0, el = "volt", ally = "drone", a = "cast1", d = "Дрон ведёт огонь по врагам."},
	orbital = {n = "Орбитальный луч", i = "⍗", t = "beam", m = 9.0, cd = 34, e = 90, r = 4.0, dur = 3.0, el = "light", fx = "burn", a = "ult", ult = true, d = "Луч со спутника преследует врагов три секунды."},
	slowtime = {n = "Стоп-время", i = "⧗", t = "slow", v = 0.18, cd = 20, e = 40, dur = 5.0, el = "void_", a = "cast1", d = "Мир замедляется, а вы нет."},
	gravity = {n = "Гравитация", i = "⊛", t = "tele", m = 2.4, cd = 11, e = 34, r = 12.0, cnt = 6, el = "void_", a = "cast1", d = "Поднимает врагов в воздух и обрушивает."},
	crystalshield = {n = "Кристальный покров", i = "◇", t = "shield", v = 0.5, cd = 18, e = 36, el = "void_", dur = 9.0, a = "cast1", boom = 2.0, d = "Щит, который взрывается, когда разбит."},
	blackhole = {n = "Чёрная дыра", i = "●", t = "hole", m = 9.0, cd = 36, e = 110, r = 9.0, dur = 4.0, el = "void_", a = "ult", ult = true, d = "Втягивает всех и схлопывается."},
	lightburst = {n = "Свет", i = "☀", t = "nova", m = 2.2, cd = 8, e = 24, r = 6.0, el = "light", fx = "stun", a = "cast", d = "Вспышка ослепляет и отбрасывает."},
	ward = {n = "Оберег", i = "⛨", t = "shield", v = 0.4, cd = 15, e = 30, el = "light", dur = 9.0, heal = 0.15, a = "cast1", d = "Щит и немного здоровья."},
	lantern = {n = "Летящий фонарь", i = "✦", t = "shot", m = 1.0, cd = 9, e = 26, cnt = 5, el = "light", a = "cast1", d = "Пять самонаводящихся огней."},
	dawn = {n = "Рассвет Морены", i = "✺", t = "nova", m = 6.0, cd = 30, e = 80, r = 9.0, el = "light", fx = "stun", waves = 2, heal = 0.4, a = "ult", ult = true, d = "Свет сметает врагов и возвращает силы."},
	frostdash = {n = "Ледяной рывок", i = "➤", t = "dash", m = 2.1, cd = 7, e = 20, len = 8.0, el = "ice", fx = "chill", a = "sword4", d = "Скольжение сквозь врагов."},
	icenova = {n = "Дыхание Инея", i = "❄", t = "nova", m = 1.8, cd = 12, e = 30, r = 6.0, el = "ice", fx = "freeze", a = "cast1", d = "Замораживает всех вокруг."},
	bats = {n = "Кровь и тень", i = "♠", t = "blades", m = 0.8, cd = 12, e = 28, cnt = 9, el = "void_", a = "cast1", leech = 0.35, d = "Стая теней возвращает здоровье."},
	midnight = {n = "Полночь", i = "☾", t = "multi", m = 1.1, cd = 30, e = 80, cnt = 10, el = "ice", fx = "freeze", a = "ult", ult = true, d = "Часы бьют десять раз. Каждый удар находит цель."}}

const FOES := {
	droid = {n = "Дрон-патрульный", vis = "droid", ai = "grunt", hp = 52, dmg = 9, def = 2, spd = 3.0, reach = 1.8, sc = 1.0, weak = "volt", atk = ["p1", "k1"], col = "#59d8ff"},
	enforcer = {n = "Каратель", vis = "droid_dark", ai = "guard", hp = 80, dmg = 13, def = 6, spd = 2.7, reach = 1.9, sc = 1.06, weak = "volt", atk = ["p3", "k2", "slam"], col = "#ff8a5a"},
	drone = {n = "Дрон", vis = "drone", ai = "shooter", hp = 30, dmg = 8, def = 0, spd = 3.6, reach = 12, sc = 1.0, weak = "ice", atk = ["shot"], col = "#59d8ff", fly = 1.5},
	knight = {n = "Мёртвый рыцарь", vis = "knight", ai = "guard", hp = 78, dmg = 13, def = 7, spd = 2.6, reach = 2.2, sc = 1.0, weak = "fire", atk = ["s1", "s2", "slam"], wpn = "w_sword", shield = true, col = "#9affc8"},
	shade = {n = "Тень", vis = "shade", ai = "dodger", hp = 48, dmg = 11, def = 1, spd = 3.8, reach = 1.8, sc = 0.95, weak = "light", atk = ["claw"], hover = true, col = "#6ac8ff"},
	treant = {n = "Древень", vis = "treant", ai = "brute", hp = 120, dmg = 16, def = 5, spd = 2.0, reach = 2.5, sc = 1.15, weak = "fire", atk = ["slam", "roots", "p3"], col = "#7affb0"},
	wisp = {n = "Блуждающий огонь", vis = "drone", ai = "shooter", hp = 28, dmg = 9, def = 0, spd = 3.4, reach = 11, sc = 0.7, weak = "ice", atk = ["shot"], col = "#9affd8", fly = 1.6},
	wolf = {n = "Лютоволк", vis = "wolf", ai = "beast", hp = 44, dmg = 11, def = 1, spd = 5.2, reach = 1.9, sc = 1.05, weak = "fire", atk = ["bite"], col = "#b0c8e0"},
	mutant = {n = "Мутант", vis = "mutant", ai = "dodger", hp = 58, dmg = 13, def = 2, spd = 4.6, reach = 1.9, sc = 1.0, weak = "fire", atk = ["claw", "leap", "k2"], col = "#ff6ad0"},
	golem_ice = {n = "Ледяной голем", vis = "golem_ice", ai = "brute", hp = 140, dmg = 17, def = 8, spd = 1.9, reach = 2.6, sc = 1.12, weak = "fire", atk = ["slam", "p3", "line"], col = "#9fe8ff"},
	golem_lava = {n = "Огненный голем", vis = "golem_lava", ai = "brute", hp = 135, dmg = 18, def = 7, spd = 2.0, reach = 2.6, sc = 1.12, weak = "ice", atk = ["slam", "p3", "line"], col = "#ffa040"},
	guardian = {n = "Страж Солнца", vis = "guardian", ai = "guard", hp = 95, dmg = 15, def = 6, spd = 3.0, reach = 2.2, sc = 1.04, weak = "void_", atk = ["s1", "s3", "k2"], wpn = "w_staff", col = "#ffd25a"},
	priest = {n = "Жрец Солнца", vis = "guardian", ai = "caster", hp = 62, dmg = 13, def = 2, spd = 2.4, reach = 11, sc = 0.95, weak = "void_", atk = ["shot3", "roots"], wpn = "w_staff2", col = "#ffd25a"}}

## Боссы: ph — наборы приёмов по фазам
const BOSS := {
	b_city = {n = "Прокуратор", t = "Голос «Директивы»", who = "proc", hp = 900, dmg = 17, def = 8, spd = 3.2, reach = 2.8, sc = 1.32, weak = "volt", col = "#ff4a6a", ph = [["p3", "k2", "shot3"], ["shot3", "charge", "slam", "rain"], ["shot5", "rain", "beam", "charge", "k2"]], adds = "droid"},
	b_king = {n = "Король Альдрик", t = "Последний, кто ждёт", who = "king", hp = 1050, dmg = 19, def = 11, spd = 3.0, reach = 3.0, sc = 1.35, weak = "fire", col = "#9affc8", wpn = "w_sword2", ph = [["s1", "s3", "slam"], ["s2", "line", "charge", "s4"], ["s3", "line", "nova", "charge", "slam"]], adds = "knight"},
	b_root = {n = "Праматерь Корней", t = "То, что под лесом", who = "root", hp = 1200, dmg = 19, def = 9, spd = 2.2, reach = 3.2, sc = 1.5, weak = "fire", col = "#7aff9a", ph = [["slam", "roots"], ["roots", "p3", "nova"], ["roots", "rain", "nova", "slam"]], adds = "wisp"},
	b_zero = {n = "Образец Ноль", t = "Первая ошибка", who = "zero", hp = 1080, dmg = 21, def = 6, spd = 4.8, reach = 2.7, sc = 1.35, weak = "fire", col = "#ff5ad0", ph = [["claw", "leap", "k2"], ["leap", "claw", "shot5"], ["leap", "blink", "claw", "nova", "shot5"]], adds = "mutant"},
	b_ice = {n = "Хранитель Стужи", t = "Замершее не умирает", who = "icel", hp = 1350, dmg = 22, def = 12, spd = 2.4, reach = 3.2, sc = 1.42, weak = "fire", col = "#9fe8ff", ph = [["slam", "line", "p3"], ["line", "nova", "slam"], ["nova", "rain", "line", "charge"]], adds = "wolf", chill = true},
	b_lava = {n = "Пожиратель Солнца", t = "Вечный голод", who = "laval", hp = 1400, dmg = 24, def = 11, spd = 2.7, reach = 3.2, sc = 1.45, weak = "ice", col = "#ff8a2a", ph = [["slam", "p3", "nova"], ["nova", "charge", "rain"], ["rain", "nova", "line", "charge", "slam"]], adds = "golem_lava"},
	b_sun = {n = "Сын Полудня", t = "Второе солнце", who = "sun", hp = 1450, dmg = 24, def = 9, spd = 3.8, reach = 3.0, sc = 1.38, weak = "void_", col = "#ffd25a", wpn = "w_staff2", ph = [["s1", "s3", "shot3"], ["blink", "beam", "s4", "clone"], ["beam", "shot5", "blink", "clone", "nova"]], adds = "guardian"},
	b_city2 = {n = "Прокуратор: Перезапуск", t = "Протокол «Вечность»", vis = "b_city", who = "proc", hp = 1700, dmg = 26, def = 11, spd = 3.8, reach = 2.9, sc = 1.42, weak = "volt", col = "#b46aff", ph = [["p3", "k2", "shot5", "charge"], ["rain", "beam", "charge", "slam"], ["beam", "rain", "shot5", "nova", "blink"]], adds = "enforcer"},
	nulla = {n = "Нулевая", t = "Та, что осталась", who = "nulla", hp = 2300, dmg = 27, def = 11, spd = 4.4, reach = 2.8, sc = 1.14, weak = "light", col = "#ff4ab8", hover = true, ph = [["blink", "claw", "shot3"], ["rain", "blink", "beam", "clone"], ["hole", "nova", "blink", "shot5", "rain", "beam"]], adds = "shade"}}

## Миры. env — варианты погоды и времени суток, сменяются по ходу задания
const WORLDS := [
	{id = "city", n = "Неон-Сити", t = "Город вечной полночи", ic = "▦", col = "#ff4a9a", env = ["r_city_night", "r_city_rain", "r_city_dawn"], foes = ["droid", "drone", "enforcer"], boss = "b_city", mus = "r_city", el = "volt"},
	{id = "king", n = "Павшее королевство", t = "Руины Эр-Валана", ic = "♜", col = "#e08a50", env = ["r_king_dusk", "r_king_storm", "r_king_night"], foes = ["knight", "shade", "wolf"], boss = "b_king", mus = "r_king", el = "fire"},
	{id = "wood", n = "Чаролесье", t = "Лес, который помнит", ic = "❦", col = "#7affb0", env = ["r_wood_glow", "r_wood_mist", "r_wood_day"], foes = ["wisp", "treant", "wolf"], boss = "b_root", mus = "r_wood", el = "nature"},
	{id = "lab", n = "Подземелья «Омни»", t = "Лаборатории под городом", ic = "⚗", col = "#5affd0", env = ["r_city_night"], foes = ["mutant", "drone", "enforcer"], boss = "b_zero", mus = "r_city", el = "volt"},
	{id = "ice", n = "Ледяные вершины", t = "Край, где время медленнее", ic = "❄", col = "#9fe8ff", env = ["r_ice_day", "r_ice_storm", "r_ice_aurora"], foes = ["wolf", "golem_ice", "shade"], boss = "b_ice", mus = "r_wood", el = "ice"},
	{id = "lava", n = "Пепельный кратер", t = "Кузня забытых богов", ic = "♨", col = "#ff8a2a", env = ["r_lava_glow", "r_lava_storm"], foes = ["golem_lava", "shade", "wisp"], boss = "b_lava", mus = "r_king", el = "fire"},
	{id = "temple", n = "Храмы Солнца", t = "Книга, написанная заранее", ic = "☥", col = "#ffd25a", env = ["r_temple_day", "r_temple_sand", "r_temple_night"], foes = ["guardian", "priest", "shade"], boss = "b_sun", mus = "r_king", el = "light"},
	{id = "station", n = "Станция «Гелиос»", t = "Последняя орбита", ic = "✇", col = "#9ab8ff", env = ["r_space", "r_space_red"], foes = ["droid", "enforcer", "drone"], boss = "b_city2", mus = "r_city", el = "volt"}]

## Задания: k — вид (main/side/secret), s — шаги. Шаги: kill [зона, враги…], collect n, break n, defend сек, reach зона, boss
const MISS := {
	city_1 = {n = "Комендантский час", g = "Очисти кварталы от патрулей", s = [["kill", "a", "droid", "droid", "drone"], ["kill", "b", "droid", "drone", "enforcer"]]},
	city_2 = {n = "Петля", g = "Разбей узлы времени", s = [["break", 3, "Узел петли"], ["kill", "a", "enforcer", "droid", "drone", "drone"]]},
	city_3 = {n = "Приговор", g = "Победи Прокуратора", s = [["reach", "boss"], ["boss"]]},
	king_1 = {n = "Вечный караул", g = "Проложи путь через заставу", s = [["kill", "a", "knight", "wolf"], ["kill", "c", "knight", "shade", "knight"]]},
	king_2 = {n = "Костёр", g = "Защити беженцев", s = [["defend", 45, "Костёр беженцев"], ["kill", "b", "knight", "shade", "wolf"]]},
	king_3 = {n = "Трон", g = "Победи короля Альдрика", s = [["kill", "a", "knight", "shade"], ["reach", "boss"], ["boss"]]},
	wood_1 = {n = "Голоса леса", g = "Собери голоса леса", s = [["collect", 6, "Голос леса", "gem"], ["kill", "b", "wisp", "wisp", "wolf"]]},
	wood_2 = {n = "Древни", g = "Дойди до Сердца леса", s = [["kill", "a", "treant", "wisp"], ["kill", "c", "treant", "wolf", "wolf"]]},
	wood_3 = {n = "Корень", g = "Победи Праматерь Корней", s = [["reach", "boss"], ["boss"]]},
	lab_1 = {n = "Ниже нулевого", g = "Зачисти лаборатории", s = [["kill", "a", "mutant", "mutant"], ["kill", "b", "mutant", "drone", "enforcer"]]},
	lab_2 = {n = "Проект «Ноль»", g = "Отключи генераторы", s = [["break", 3, "Генератор"], ["collect", 3, "Запись архива", "shardkey"]]},
	lab_3 = {n = "За стеклом", g = "Победи Образец Ноль", s = [["kill", "a", "mutant", "mutant", "mutant"], ["reach", "boss"], ["boss"]]},
	ice_1 = {n = "Кристаллы памяти", g = "Собери кристаллы памяти", s = [["collect", 7, "Кристалл памяти", "shardkey"], ["kill", "c", "wolf", "wolf", "golem_ice"]]},
	ice_2 = {n = "Буря", g = "Не дай костру погаснуть", s = [["defend", 55, "Сигнальный костёр"], ["kill", "a", "golem_ice", "shade", "wolf"]]},
	ice_3 = {n = "Замершее сердце", g = "Победи Хранителя Стужи", s = [["reach", "boss"], ["boss"]]},
	lava_1 = {n = "Кузня богов", g = "Пробейся к кузне", s = [["kill", "a", "golem_lava", "wisp"], ["kill", "b", "golem_lava", "shade", "shade"]]},
	lava_2 = {n = "Три печи", g = "Разрушь печи вулкана", s = [["break", 3, "Печь"], ["kill", "c", "golem_lava", "golem_lava"]]},
	lava_3 = {n = "Проглотивший солнце", g = "Победи Пожирателя Солнца", s = [["kill", "a", "wisp", "wisp", "golem_lava"], ["reach", "boss"], ["boss"]]},
	temple_1 = {n = "Плиты судьбы", g = "Найди плиты пророчества", s = [["collect", 6, "Плита пророчества", "shardkey"], ["kill", "a", "guardian", "priest"]]},
	temple_2 = {n = "Слишком рано", g = "Пройди испытание стражей", s = [["kill", "b", "guardian", "guardian", "priest"], ["kill", "c", "guardian", "shade", "priest"]]},
	temple_3 = {n = "Полдень", g = "Победи Сына Полудня", s = [["reach", "boss"], ["boss"]]},
	station_1 = {n = "Сорок два", g = "Защити криокапсулы", s = [["kill", "a", "droid", "enforcer"], ["defend", 60, "Пульт жизнеобеспечения"]]},
	station_2 = {n = "Глушители", g = "Отключи глушители", s = [["break", 3, "Глушитель"], ["kill", "c", "enforcer", "enforcer", "drone", "drone"]]},
	station_3 = {n = "Мостик", g = "Поднимись на мостик", s = [["kill", "a", "enforcer", "droid", "drone"], ["reach", "boss"], ["boss"]]},
	final = {n = "Точка Ноль", g = "Останови Нулевую", s = [["boss"]], w = "hub", boss = "nulla"},
	side_city = {k = "side", w = "city", n = "Срочная доставка", g = "Собери посылки с лекарствами", s = [["collect", 8, "Посылка", "crate_s"]]},
	side_king = {k = "side", w = "king", n = "Против мёртвых", g = "Разгони мародёров", s = [["kill", "c", "shade", "shade", "wolf"], ["kill", "b", "knight", "shade", "shade"]]},
	side_wood = {k = "side", w = "wood", n = "Логово", g = "Успокой стаю", s = [["kill", "b", "wolf", "wolf", "wolf"], ["kill", "c", "wolf", "wolf", "treant"]]},
	side_lab = {k = "side", w = "lab", n = "Генеральная уборка", g = "Выключи роботов", s = [["kill", "c", "droid", "droid", "drone"], ["kill", "b", "droid", "enforcer", "drone"]]},
	side_ice = {k = "side", w = "ice", n = "Топливо", g = "Собери топливо экспедиции", s = [["collect", 6, "Канистра топлива", "crate_s"], ["kill", "a", "wolf", "wolf"]]},
	side_lava = {k = "side", w = "lava", n = "Переправа", g = "Удержи переправу", s = [["defend", 50, "Переправа"]]},
	side_temple = {k = "side", w = "temple", n = "Проклятая посуда", g = "Разбей проклятые вазы", s = [["smash", 12, "Проклятая ваза"], ["kill", "a", "shade", "shade", "shade"]]},
	side_station = {k = "side", w = "station", n = "Сигнал", g = "Продержись до отключения", s = [["defend", 50, "Глушитель"]]},
	sec_city = {k = "secret", w = "city", n = "Лапша в три часа ночи"}, sec_king = {k = "secret", w = "king", n = "Урок щита"}, sec_wood = {k = "secret", w = "wood", n = "Ответ леса"}, sec_lab = {k = "secret", w = "lab", n = "Подпись"}, sec_ice = {k = "secret", w = "ice", n = "Чай в ладонях"}, sec_lava = {k = "secret", w = "lava", n = "Слово Кая"}, sec_temple = {k = "secret", w = "temple", n = "Помнить за нас"}, sec_station = {k = "secret", w = "station", n = "До завтра"}}
const TRIALS := {surv = ["Выживание", "Бесконечные волны. Каждая пятая — с чемпионом.", "∞"], rush = ["Череда боссов", "Все побеждённые боссы подряд, без передышки.", "☠"], time = ["Гонка со временем", "Уничтожь как можно больше врагов за 120 секунд.", "⧗"]}
const DIFF := [["Обычный", 1.0, 1.0], ["Героический", 1.9, 1.8], ["Кошмар", 3.2, 3.0]]   ## название, сила врагов, награда

## Снаряжение: сл — слот, stat — основная характеристика
const GEAR := {
	edge = {s = "weapon", n = "Клинок рассвета", st = {atk = 6}}, fang = {s = "weapon", n = "Клык бури", st = {atk = 4, crit = 4}}, ember = {s = "weapon", n = "Сердце горна", st = {atk = 5, pow = 6}}, echo = {s = "weapon", n = "Отголосок", st = {atk = 4, leech = 2}},
	plate = {s = "armor", n = "Латы заставы", st = {def = 5, hp = 20}}, silk = {s = "armor", n = "Плащ сумерек", st = {def = 2, spd = 4, hp = 15}}, core = {s = "armor", n = "Реактивный доспех", st = {def = 4, en = 8}}, bark = {s = "armor", n = "Кора древня", st = {def = 3, hp = 35}},
	sand = {s = "art", n = "Песочные часы", st = {cdr = 5}}, tear = {s = "art", n = "Слеза Нейры", st = {hp = 25, leech = 1}}, coin = {s = "art", n = "Монета удачи", st = {gold = 10, crit = 2}}, eye = {s = "art", n = "Око шторма", st = {crit = 5}}, seed = {s = "art", n = "Семя света", st = {pow = 8}}, gear_ = {s = "art", n = "Вечная шестерня", st = {en = 12}}, feather = {s = "art", n = "Перо", st = {spd = 5}}, skull = {s = "art", n = "Череп голема", st = {def = 4, hp = 15}}}
const STAT := {atk = "Атака", hp = "Здоровье", def = "Защита", spd = "Скорость, %", crit = "Крит, %", pow = "Сила магии, %", cdr = "Перезарядка, −%", en = "Энергия", leech = "Вампиризм, %", gold = "Золото, +%"}
const RMUL := [1.0, 1.5, 2.2, 3.1, 4.4]
const GLYPH := {weapon = "⚔", armor = "⛨", art = "✧"}

const TREE := [
	["Сила", "#ff8a5a", [["might", "Мощь", "+8% урона ударов", 3], ["breaker", "Сокрушитель", "+15% урона по щитам и боссам", 3], ["fury", "Ярость", "+4% урона за каждые 10 ударов серии", 2], ["execute", "Добивание", "+40% урона раненым врагам", 1]]],
	["Стойкость", "#7ac8ff", [["vigor", "Живучесть", "+10% здоровья", 3], ["guard", "Стена", "Блок крепче на 6%", 3], ["mend", "Второе дыхание", "Победы лечат на 3%", 2], ["phoenix", "Феникс", "Раз за задание вернуться к жизни", 1]]],
	["Дух", "#c08aff", [["focus", "Сосредоточение", "+10% силы способностей", 3], ["flow", "Поток", "+12% набора энергии", 3], ["quick", "Ритм", "−5% перезарядки", 2], ["overload", "Перегрузка", "Супер-удар сильнее на 25%", 1]]]]
const PETS := {pet_wisp = ["Огонёк", "Лечит понемногу каждые 6 секунд", {start = true}, 1], pet_drone = ["Жук-7", "Стреляет по ближайшему врагу", {gold = 1200}, 1], pet_owl = ["Сова Перекрёстка", "+15% золота и опыта, показывает тайники", {cry = 90}, 2], pet_cub = ["Волчонок Снежок", "Кусает врагов рядом с тобой", {quest = "side_wood", cry = 140}, 2]}

const ACH := {
	first = ["Первый шаг", "Заверши задание", "missions", 1, 10], m10 = ["Хранитель", "Заверши 10 заданий", "missions", 10, 25], m50 = ["Живая легенда", "Заверши 50 заданий", "missions", 50, 80], kill100 = ["Сотня", "Победи 100 врагов", "kills", 100, 20], kill1000 = ["Тысяча", "Победи 1000 врагов", "kills", 1000, 90],
	combo5 = ["Мастер тайных серий", "Открой 3 тайные серии", "secrets_combo", 3, 30], hit50 = ["Без остановки", "Серия из 50 ударов", "best_combo", 50, 30], parry25 = ["Зеркало", "Отрази 25 ударов", "parries", 25, 25], perfect25 = ["Призрак", "25 идеальных уклонений", "perfects", 25, 25], bosses8 = ["Убийца титанов", "Победи 8 разных боссов", "bosses", 8, 100],
	srank5 = ["Безупречность", "Получи 5 рангов S", "sranks", 5, 50], heroes4 = ["Отряд", "Открой 4 героев", "heroes", 4, 40], heroes8 = ["Все дома", "Открой всех героев", "heroes", 8, 150], secret8 = ["Память Нулевой", "Найди 8 воспоминаний", "secrets", 8, 100], break100 = ["Слон в лавке", "Разбей 100 предметов", "breaks", 100, 20], mythic = ["Реликвия", "Получи мифический предмет", "mythics", 1, 60],
	wave15 = ["Последний рубеж", "Дойди до 15-й волны", "best_wave", 15, 50], bond5 = ["Верный друг", "Доведи узы с героем до 5", "max_bond", 5, 50], story_end = ["Иней и пепел", "Заверши историю Веры", "story", 1, 60], streak7 = ["Семь рассветов", "Семь дней подряд", "best_streak", 7, 40]}
const DAILY := {kill = ["Победи 25 врагов", "kills", 25, 120, 4], mis = ["Заверши 2 задания", "missions", 2, 150, 5], parry = ["Отрази 3 удара", "parries", 3, 100, 4], brk = ["Разбей 12 предметов", "breaks", 12, 100, 3], ult = ["Примени супер-удар 3 раза", "ults", 3, 120, 4], perf = ["Идеально уклонись 3 раза", "perfects", 3, 110, 4], boss = ["Победи босса", "boss_kills", 1, 180, 6], elem = ["Примени 15 способностей", "casts", 15, 110, 4]}
const STREAK := [[150, 0], [0, 10], [300, 0], [0, 20], [500, 5], [0, 35], [800, 60]]   ## золото, кристаллы по дням
const BOND := {
	bran = ["Бран спит сидя. Говорит, что так удобнее вставать.", "На щите Брана девятнадцать зарубок. По одной на каждого, кто успел уйти.", "Он научил весь Перекрёсток печь хлеб. Горький, как на заставе.", "Двадцатая зарубка появилась вчера. «Это ты», — сказал Бран."],
	yara = ["Яра здоровается с деревьями первой. С людьми — третьей.", "Её первая стрела до сих пор летит. Лес не хочет её ронять.", "Она призналась, что боится тишины без птиц.", "Теперь лес шепчет и твоё имя. Яра подсказала произношение."],
	kai = ["Кай ворует ложки. Возвращает на день раньше, чем украл.", "Украденная секунда лежит у него в медальоне. Он её ни разу не потратил.", "На крыше Неон-Сити у него есть сад. Помидоры и мята.", "«Если станет совсем плохо, секунда твоя», — сказал Кай."],
	orvin = ["Орвин поправляет ударения врагов прямо в бою.", "В огне библиотеки он спас одну книгу. Детскую.", "По вечерам он диктует сгоревшие книги Нейре. Готово уже сорок.", "Сорок первую он написал сам. На первой странице — посвящение хранителю."],
	astra = ["Астра учится шутить. Пока смешно только ей.", "Она помнит стихи инженера, но не помнит его лица.", "Шесть других Астр молчат. Она говорит за всех семерых.", "Она выбрала себе день рождения: день, когда вы встретились."],
	eon = ["Эон заваривает чай ровно три минуты. Вселенских.", "Он помнит конец каждой истории и всё равно просит рассказать.", "Однажды он проиграл в шахматы. Нарочно. Чтобы кто-то улыбнулся.", "«Я ошибался, — сказал Эон. — Такого конца я ещё не видел»."],
	vera = ["Вера считает ступени. На Перекрёстке их сорок две.", "Она оставила в Мглинске записку: «Буду к ужину».", "В термосе никогда не кончается чай. Она подозревает бабушку.", "Вера повесила на портал фонарь. Чтобы было куда возвращаться."],
	ilmar = ["Ильмар починил все часы Перекрёстка. Теперь они спорят.", "Он играет на виолончели, когда думает, что никто не слышит.", "«Вечность терпима, — сказал он, — если есть с кем опаздывать».", "Он подарил тебе карманные часы. Они идут только рядом с друзьями."]}
const LORE := {
	city = ["Указ № 0: опоздание приравнивается к измене. Подпись стёрта.", "Граффити: «Вчера снова сегодня». Дата под ним меняется сама.", "Кассета курьера: «Если слышишь это, я ещё еду»."], king = ["Письмо принца: «Отец, не жди. Закрой ворота». Печать не сломана.", "Счёт кузнеца за триста лет. Последняя строка: «Не платят, но здороваются».", "Камень у могилы: «Он был хороший пёс»."], wood = ["На коре вырезана мелодия. Если провести пальцем, она звучит.", "Гриб помнит, кто на него наступил. И не прощает.", "Гнездо, свитое из лент. На одной написано: «Нейре 7 лет»."], lab = ["Меню столовой «Омни». Все блюда зачёркнуты, кроме компота.", "Журнал: «Испытуемая спит. Время вокруг неё идёт медленнее. Красиво».", "Служебная записка: «Прекратите давать Образцу имя»."],
	ice = ["Дневник экспедиции обрывается на слове «тепло».", "В льдине застыла бабочка. Её крылья чуть-чуть двигаются.", "Карта вершин. Кто-то дорисовал на ней улыбку."], lava = ["Клеймо кузнеца: молот и слеза.", "Список заказов богов. Последний: «колыбель».", "Наковальня тёплая. Хотя печь погасла век назад."], temple = ["Фреска: восемь фигур держатся за руки. Девятая стоит в стороне.", "Солнечные часы показывают время, которого ещё не было.", "Надпись жрецов: «Мы знали. Мы не успели сказать»."], station = ["Табличка каюты: «Астра-1». Ниже: «-2», «-3»… до семи.", "Бортовой журнал: «Земля опять красивая. Записал, чтобы не забыть».", "Рисунок маркером на шлюзе: восемь человечков и надпись «до завтра»."]}
static func world(id: String) -> Dictionary:
	for w: Dictionary in WORLDS: if w.id == id: return w
	return {id = "hub", n = "Перекрёсток", t = "Точка Ноль", ic = "✦", col = "#ff4ab8", env = ["r_hub"], foes = ["shade", "enforcer", "mutant"], boss = "nulla", mus = "r_final", el = "void_"}
static func world_of(m: String) -> String: return str(MISS[m].get("w", m.get_slice("_", 0)))
static func windex(id: String) -> int:
	for i in WORLDS.size(): if WORLDS[i].id == id: return i
	return WORLDS.size()
## Порядок основных заданий
static func main_list() -> Array:
	var a: Array = []; for k: String in MISS: if MISS[k].get("k", "main") == "main": a.append(k)
	return a
