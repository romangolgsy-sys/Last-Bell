extends Resource
class_name JobPresets

static func build_all() -> Array:
	var arr: Array = []
	arr.append(_mk("courier", "Курьер", JobData.Kind.COURIER, 50, 2.5, true, ""))
	arr.append(_mk("loader", "Грузчик", JobData.Kind.LOADER, 70, 3.0, false, ""))
	arr.append(_mk("taxi", "Таксист", JobData.Kind.TAXI, 90, 3.5, true, ""))
	arr.append(_mk("programmer", "Программист", JobData.Kind.PROGRAMMER, 140, 5.0, false, "info"))
	arr.append(_mk("pizzeria", "Пиццерия", JobData.Kind.PIZZERIA, 40, 2.0, false, ""))
	arr.append(_mk("cafe", "Кафе", JobData.Kind.CAFE, 45, 2.0, false, ""))
	arr.append(_mk("shop", "Магазин", JobData.Kind.SHOP, 40, 2.0, false, ""))
	return arr

static func _mk(id: String, name_ru: String, kind: JobData.Kind, pay: int, time: float, lic: bool, skill: String) -> JobData:
	var d := JobData.new()
	d.id = id
	d.display_name = name_ru
	d.kind = kind
	d.pay_per_task = pay
	d.task_time_min = time
	d.requires_license = lic
	d.requires_skill = skill
	return d
