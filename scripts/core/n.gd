class_name N
extends RefCounted
## Big-number helpers. Every amount in the game is stored as its log10,
## so values can grow far past normal float limits (1e308) with no cost.

const ZERO := -1.0e300
const LN10 := 2.302585092994046
const SUFFIXES := ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc",
	"UDc", "DDc", "TDc", "QaDc", "QiDc", "SxDc", "SpDc", "OcDc", "NoDc", "Vg"]


static func log10(x: float) -> float:
	return log(x) / LN10


static func is_zero(a: float) -> bool:
	return a < -1.0e299


## Converts a plain number to log form.
static func of(x: float) -> float:
	if x <= 0.0:
		return ZERO
	return log10(x)


## Converts log form back to a plain float (only safe for small values).
static func val(a: float) -> float:
	if is_zero(a):
		return 0.0
	if a > 307.0:
		return 1.0e307
	return pow(10.0, a)


static func add(a: float, b: float) -> float:
	if is_zero(a):
		return b
	if is_zero(b):
		return a
	var hi := maxf(a, b)
	var lo := minf(a, b)
	var d := lo - hi
	if d < -17.0:
		return hi
	return hi + log10(1.0 + pow(10.0, d))


## a - b, clamped to zero.
static func sub(a: float, b: float) -> float:
	if is_zero(b):
		return a
	if b >= a:
		return ZERO
	var d := b - a
	if d < -17.0:
		return a
	var r := 1.0 - pow(10.0, d)
	if r <= 1.0e-12:
		return ZERO
	return a + log10(r)


## log10(1 + k * 10^a), safe for huge a.
static func log1p_k(a: float, k: float) -> float:
	if is_zero(a) or k <= 0.0:
		return 0.0
	var t := a + log10(k)
	if t > 15.0:
		return t
	return log10(1.0 + pow(10.0, t))


## Formats a log-form amount for display.
static func fmt(a: float, decimals_small: bool = false) -> String:
	if is_zero(a) or a < -6.0:
		return "0"
	if a < 3.0:
		var v := pow(10.0, a)
		if decimals_small and v < 100.0:
			return "%.2f" % v if v < 10.0 else "%.1f" % v
		return str(int(floor(v + 0.0001)))
	var idx := int(floor(a / 3.0))
	if idx < SUFFIXES.size():
		var mant := pow(10.0, a - idx * 3.0)
		if mant >= 999.995:
			mant = 1.0
			idx += 1
			if idx >= SUFFIXES.size():
				return sci(a)
		var s: String
		if mant < 10.0:
			s = "%.2f" % mant
		elif mant < 100.0:
			s = "%.1f" % mant
		else:
			s = "%.0f" % mant
		return s + SUFFIXES[idx]
	return sci(a)


static func sci(a: float) -> String:
	var e := floorf(a)
	var m := pow(10.0, a - e)
	if m >= 9.995:
		m = 1.0
		e += 1.0
	if e >= 1.0e6:
		return "e%s" % fmt(log10(e))
	return "%.2fe%d" % [m, int(e)]


## Formats a plain float multiplier like x1.25 or x3.4K.
static func fmt_mult(log_mult: float) -> String:
	if log_mult < 3.0:
		var v := pow(10.0, log_mult)
		if v < 10.0:
			return "x%.2f" % v
		if v < 100.0:
			return "x%.1f" % v
		return "x%d" % int(round(v))
	return "x" + fmt(log_mult)


static func fmt_time(sec: float) -> String:
	sec = maxf(sec, 0.0)
	if sec < 60.0:
		return "%ds" % int(sec)
	if sec < 3600.0:
		return "%dm %02ds" % [int(sec / 60.0), int(sec) % 60]
	if sec < 86400.0:
		return "%dh %02dm" % [int(sec / 3600.0), int(sec / 60.0) % 60]
	return "%dd %02dh" % [int(sec / 86400.0), int(sec / 3600.0) % 24]
