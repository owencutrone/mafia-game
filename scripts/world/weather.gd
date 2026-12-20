class_name Weather
extends RefCounted
## Weather and day events, a pure function of the day number and the hour, so it needs no saving:
## rain on some nights, fog on some mornings, a Sunday parade, a Saturday street market and
## construction crews on weekdays. Day 1 is a Friday (the opening says "Friday night").

const DAYS := ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]


static func weekday(day: int) -> int:
	return posmod(day + 3, 7) # 0 = Monday


static func rainy_night(day: int) -> bool:
	return posmod(day * 7 + 3, 4) == 0 # the evening of `day` into the small hours of day + 1


static func foggy_morning(day: int) -> bool:
	return posmod(day, 3) == 0 or rainy_night(day - 1)


## 0..1 rain at this moment.
static func rain(day: int, h: float) -> float:
	h = fposmod(h, 24.0)
	if h >= 19.0 and rainy_night(day):
		return clampf((h - 19.0) / 1.0, 0.0, 1.0)
	if h < 5.0 and rainy_night(day - 1):
		return clampf((5.0 - h) / 1.0, 0.0, 1.0)
	return 0.0


## 0..1 fog, thickest around 6 AM.
static func fog(day: int, h: float) -> float:
	h = fposmod(h, 24.0)
	if h < 4.5 or h > 8.5 or not foggy_morning(day):
		return 0.0
	return clampf(1.0 - absf(h - 6.0) / 2.5, 0.0, 1.0)


static func parade(day: int, h: float) -> bool:
	return weekday(day) == 6 and h >= 11.0 and h <= 16.0


static func market(day: int, h: float) -> bool:
	return weekday(day) == 5 and h >= 8.0 and h <= 17.0


## Construction site number `i` (0..n) has a crew in for six days out of every ten.
static func site_active(day: int, i: int) -> bool:
	return posmod(day + i * 3, 10) < 6


static func crew_working(day: int, h: float) -> bool:
	return weekday(day) < 5 and h >= 7.0 and h <= 17.0


## One line for the news ticker, or "".
static func headline(day: int, h: float) -> String:
	if parade(day, h):
		return "Sunday parade down Tenth Street. Expect crowds and closed lanes."
	if market(day, h):
		return "Saturday street market is open in Old Town."
	if rain(day, h) > 0.5:
		return "Heavy rain tonight. The roads are slick."
	if fog(day, h) > 0.5:
		return "Fog this morning. Drive careful."
	return ""
