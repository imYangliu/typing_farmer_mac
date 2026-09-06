class_name KeyStatistics
extends RefCounted
## Aggregate physical-key counts only: no characters, event order or application names.
const LIMIT = 999999999999
var lifetime: Dictionary = {}
var days: Dictionary = {}
var started: String = ""

static func today() -> String:
	return Time.get_date_string_from_system(false)

static func valid_date(value: String) -> bool:
	var parts = value.split("-")
	if parts.size() != 3 or value.length() != 10: return false
	for part in parts:
		if not part.is_valid_int(): return false
	var year = int(parts[0])
	var month = int(parts[1])
	var day = int(parts[2])
	if year < 1970 or year > 9999 or month < 1 or month > 12: return false
	var lengths = [31,29 if year%4 == 0 and (year%100 != 0 or year%400 == 0) else 28,31,30,31,30,31,31,30,31,30,31]
	return day >= 1 and day <= lengths[month-1] and value == "%04d-%02d-%02d" % [year,month,day]

static func valid_counts(value: Variant) -> bool:
	if not value is Dictionary or value.size() > 128: return false
	for key in value:
		if not key is String or not key.is_valid_int() or str(int(key)) != key or int(key) < 0 or int(key) > 127: return false
		var count = value[key]
		if not (count is int or count is float) or not is_finite(float(count)) or count < 0 or count > LIMIT or float(count) != floorf(float(count)): return false
	return true

func record(code: int, count: int, date: String = "") -> void:
	if code < 0 or code > 127 or count <= 0: return
	if date.is_empty(): date = today()
	if not valid_date(date): return
	if started.is_empty() or date < started: started = date
	var key = str(code)
	lifetime[key] = mini(LIMIT,int(lifetime.get(key,0))+count)
	if not days.has(date): days[date] = {}
	days[date][key] = mini(LIMIT,int(days[date].get(key,0))+count)
	var dates = days.keys()
	dates.sort()
	while dates.size() > 31: days.erase(dates.pop_front())

static func date_before(date: String, offset: int) -> String:
	# Calendar arithmetic at midnight avoids DST-dependent 23/25-hour local days.
	return Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_datetime_string(date+"T00:00:00"))-offset*86400).substr(0,10)

func counts(period: int, date: String = "") -> Dictionary:
	if date.is_empty(): date = today()
	if period == 2: return lifetime.duplicate()
	if period == 0: return days.get(date,{}).duplicate()
	var result: Dictionary = {}
	for i in range(7):
		for key in days.get(date_before(date,i),{}): result[key] = int(result.get(key,0))+int(days[date_before(date,i)][key])
	return result

static func total(values: Dictionary) -> int:
	var result: int = 0
	for value in values.values(): result += int(value)
	return result

func to_dict() -> Dictionary:
	return {"lifetime":lifetime.duplicate(),"days":days.duplicate(true),"started":started}

func restore(data: Variant) -> bool:
	if not data is Dictionary or not valid_counts(data.get("lifetime",{})): return false
	var history = data.get("days",{})
	var start = data.get("started","")
	if not history is Dictionary or history.size() > 31 or not start is String or (start != "" and not valid_date(start)): return false
	var sum: Dictionary = {}
	for date in history:
		if not date is String or not valid_date(date) or not valid_counts(history[date]): return false
		for key in history[date]: sum[key] = int(sum.get(key,0))+int(history[date][key])
	for key in sum:
		if int(sum[key]) > int(data.get("lifetime",{}).get(key,0)): return false
	lifetime = data.get("lifetime",{}).duplicate()
	days = history.duplicate(true)
	for key in lifetime: lifetime[key] = int(lifetime[key])
	for date in days:
		for key in days[date]: days[date][key] = int(days[date][key])
	started = start
	return true
