extends RefCounted

# The first entries follow the order of the optional vehicle collection.
const LC="https://libertycity.net/files/gta-5/"
const CC="https://creativecommons.org/licenses/by/4.0/"
const SF="https://sketchfab.com/3d-models/"
const UNKNOWN="Автор в присланном архиве не указан."
const PRIVATE="Для личной сборки. Разрешение на публикацию не найдено."
const CAR="CC BY 4.0  ·  Адаптированы кузов, материалы и колёса."
const BOOK=[
["Land Cruiser  ·  J200","ланд Крузер.zip  /  g2020s",UNKNOWN,"",PRIVATE,[]],
["Мотоцикл  ·  BF400","мотоцикл.zip  /  bf400",UNKNOWN,"",PRIVATE,[]],
["Эвакуатор  ·  MAN","эвакуатор.zip  /  flatbed",UNKNOWN,"",PRIVATE,[]],
["Электробус  ·  КАМАЗ-6282","КАМАЗ автобус.zip  /  LP_cars_Games_Group","DeniS_TelegiN (xakep_tm 2025)  ·  FR_Bunny","Димон Рязанов  ·  Данил Мавлеткулов","Личное или некоммерческое использование. Сохранить концепцию.",[["Публикация группы",LC+"235894-kamaz-6282.html"],["Поиск группы в VK","https://vk.com/search?c%5Bq%5D=LP_cars_Games_Group&c%5Bsection%5D=communities"]]],
["Volvo FH 4 XL 2012  ·  полуприцеп","Volvo FH 4 XL 2012  /  vofh4 + tral4","На LibertyCity одноимённый мод подписал Rukha Aliev.","В архиве автор не указан, версия публикации отличается.",PRIVATE,[["Связанная публикация","https://libertycity.ru/files/gta-5/241676-volvo-fh-4-xl-2012-add-on-trailer.html"]]],
["Платформа-амфибия","амфибия.zip  /  Amphibious Transport Platform","Grom  ·  ElCreador","В инструкции к архиву указано имя Grom.",PRIVATE,[["LibertyCity",LC+"124777-amphibious-transport-platform-add-on.html"]]],
["Гидроцикл  ·  Yamaha FX HO 2011","квадроцикл.zip  /  FX HO Jetski v1.0","Asyr0n Gaming  ·  Tonebee [DTD]","Ссылки из архива LibertyCity","Автор просит не распространять модель.",[["Tonebee","https://www.patreon.com/tonebee"],["DTDesigns","https://www.patreon.com/dtdesigns"],["Asyr0n","https://bit.ly/Asyr0nGamingPatreon"]]],
["Сухогруз  ·  Urchin","Urchin Bulk Carrier  /  Add-On + FiveM 1.0","Конвертация и доработка — Jimmy.R","Исходная модель из War Thunder.",PRIVATE,[["GTA5-Mods","https://www.gta5-mods.com/vehicles/urchin-add-on-fivem"],["LibertyCity",LC+"198568-urchin-bulk-carrier-add-on-fivem-1.0.html"]]],
["Плавучий кран  ·  ORDC","верфь .zip  /  Oil Rig Dual Crane-Vessel v2","Автор мода — elcreador","В инструкции указана модель с desirefx.me.",PRIVATE,[["GTAinside","https://www.gtainside.com/gta5/boats/119560-oil-rig-dual-crane-vessel-v2-add-on/"],["LibertyCity",LC+"124717-oil-rig-dual-crane-vessel-add-on.html"]]],
["Ми-35М  ·  Hind","Mil Mi-35M Hind  /  v1.0  ·  LibertyCity","SkylineGTRFreak и Echo  ·  модель из War Thunder","Конвертация и доработка — SkylineGTRFreak.","В видео автор просит указать его имя и канал YouTube.",[["YouTube · SkylineGTRFreak","https://www.youtube.com/user/SkylineGTRR34Freak"],["LibertyCity",LC+"240323-mil-mi-35m-hind-add-on-1-0.html"]]],
["BMW M4 Competition","Sketchfab  /  M Package","SRT Performance™  ·  TheRealSRT","",CAR,[["Модель",SF+"bmw-m4-competition-m-package-5c0a2dafb1ad408d9fc9eeef9aee531b"],["Лицензия",CC]]],
["Range Rover Sport 2018","Sketchfab","diw3d","",CAR,[["Модель",SF+"range-rover-sport-2018-d1fe581b3baf4af89275e9aa9a1392e2"],["Лицензия",CC]]],
["CarConcept","Khronos Group  /  glTF Sample Assets","Eric Chadwick  ·  Darmstadt Graphics Group GmbH, 2024","",CAR,[["Модель","https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/CarConcept"],["Лицензия",CC]]],
["Персонажи и анимация","Microsoft Rocketbox Avatar Library  /  Avatar Studio","Microsoft  ·  Rohit Biradar","Адаптированы одежда, движения и анимации.","MIT  ·  Полные уведомления сохранены в CREDITS.txt.",[["Rocketbox","https://github.com/microsoft/Microsoft-Rocketbox"],["Avatar Studio","https://github.com/memoriesrohit/avatar-studio"]]],
["Земля и облака","NASA  /  three-globe и webgl-earth","Карты поверхности и ночных огней — NASA.","Облака — Bjørn Sandvik.","Текстуры оптимизированы для мобильных устройств.",[["Земля","https://github.com/vasturiano/three-globe/tree/master/example/img"],["Облака","https://github.com/turban/webgl-earth"]]],
["Звуки двигателей","Racing car engine sound loops  /  OpenGameArt","Шесть записей из набора Border Run.","В SCM City добавлены сведение и смена передач.","CC0",[["Записи","https://opengameart.org/content/racing-car-engine-sound-loops"],["Border Run","https://github.com/yashimosh/border-run/blob/main/CREDITS.md"]]],
["Звуки моря и погоды","SCM City  /  Sound","Прибой, волны у корпуса, дождь и гром.","Подводная среда и дыхание через регулятор.","Оригинальные звуковые эффекты для игры.",[]],
["Зои","L4DZoey  /  скин.zip",UNKNOWN,"Перенесены сетка и текстуры. Привязка SCM City.",PRIVATE,[]],
["Обои телефона","Real Phones v1  /  LibertyCity","T9X69","Три фона, оболочка и приложения SCM City.",PRIVATE,[]],
["Побережье и горы","Secret Beach House  ·  Mr.Vill","Galileo Michael Mansion и Cave Villa  ·  mixtro","Адаптация для SCM City. Исходные карты не включены.","",[]],
["Недвижимость","Penthouse, Luxury Mansion, Small Modern House 7","Sun Valley 1.3, Two-Car Garages",UNKNOWN,"Новые постройки и логика гаражей SCM City.",[]],
["Западный мыс","SeaVillaFull NoCars.xml и Clinton.xml","Ориентиры для планировки из присланных архивов.","Модели вилл, подъезды, лестницы и скалы созданы в SCM City.","Оба XML используются только как ориентиры.",[]],
["Звуки улицы","SCM City  /  Sound","Шаги по тротуару, птицы в кронах деревьев.","Захлопывание двери при выходе из машины.","Записи смонтированы и сведены для игры.",[]],
["АЗС и причалы","Persian Old Gas Station",UNKNOWN,"Из присланных файлов взяты колонка и часть навеса.",PRIVATE,[]],
["Деревья и кустарники","Beta Vegetation & Props",UNKNOWN,"Семь моделей из присланного архива. Ветер и сезоны SCM City.",PRIVATE,[]],
["Городская полиция","Police Station  /  план и фотографии",UNKNOWN,"Зал, камеры и фасад построены заново в SCM City.","",[]],
["Аэропорт Северный","Tataviam International Airport  /  mixtro","Схема использована как ориентир.","Терминал, подъезд, диспетчерская и полосы SCM City.","",[]],
["Вилла Маяк","Presidential Luxury Village  /  MrVill","Ориентир для террасы, отделки и остекления.","Здание и лестница созданы для SCM City.","",[]],
["База Скала","Raven Rock  /  Sanghelios","Mother Base 3  /  rig.xml","Адаптация для острова и морских платформ.","Обе схемы использованы как ориентиры.",[]],
["Орбитальный порт","Sat One  /  Sat-One.xml",UNKNOWN,"Антенны и обзорная галерея созданы для SCM City.","",[]]
]
var index=0
var back="settings"
func command(h,key):
	if key=="credits":
		back=h.page
		if back=="depot":index=h.g.depot.index
		h.panel("credits")
	elif key=="refBack":h.panel(back)
	elif key in ["refPrev","refNext","refGroup"]:
		index=(10 if index<10 else 0) if key=="refGroup" else posmod(index+(-1 if key=="refPrev" else 1),BOOK.size())
	elif key.begins_with("refUrl"):
		var url=BOOK[index][5][int(key.right(1))][1]
		if OS.shell_open(url)!=OK:
			DisplayServer.clipboard_set(url)
			h.g.note("Ссылка скопирована")
	else:return false
	return true

func draw(h,x,y):
	var item=BOOK[index]
	h.label(x,y+21,"МОДЫ И АВТОРЫ     /     %02d из %02d"%[index+1,BOOK.size()],19,h.SOFT)
	h.button("refGroup",x+431,y-16,259,50,"Материалы игры  ›" if index<10 else "Транспорт  ›",Color("26465c"),h.MINT,18)
	h.label(x,y+81,item[0],28,h.MINT)
	h.label(x,y+118,item[1],19,h.SOFT)
	h.label(x,y+165,item[2],21)
	h.label(x,y+198,item[3],19)
	h.label(x,y+242,item[4],17,h.WARM)
	var links=item[5]
	if links.is_empty():h.label(x,y+307,"" if item[1]=="SCM City  /  Sound" else "В архиве нет ссылки на страницу автора.",18,h.SOFT)
	else:
		var step=702./links.size()
		for i in links.size():h.button("refUrl"+str(i),x+i*step,y+271,step-12,59,links[i][0]+"  ↗",Color("24506a"),h.ICE,17)
	h.button("refBack",x,y+364,186,63,"Назад")
	h.button("refPrev",x+200,y+364,236,63,"‹  Предыдущая")
	h.button("refNext",x+450,y+364,240,63,"Следующая  ›",h.MINT,h.INK)
