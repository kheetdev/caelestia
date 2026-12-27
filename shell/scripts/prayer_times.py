#!/usr/bin/env python3
"""Prayer times for a place, computed rather than fetched.

Standard solar position (NOAA's equations), then the usual definitions:

  Fajr    the sun is `fajr` degrees below the horizon, before sunrise
  Sunrise the upper limb touches the horizon, refracted by 0.833 degrees
  Dhuhr   the sun crosses the meridian
  Asr     the shadow of an object is `asr` times its length plus the noon shadow
  Maghrib the upper limb touches the horizon, after sunset
  Isha    the sun is `isha` degrees below the horizon, after sunset

Angles come from the method table below. Cairo uses the Egyptian General Authority's
(19.5 / 17.5, shadow factor 1), which is Aladhan's method 5.

Prints JSON so the shell's service can read it:

  {"city": "Cairo", "days": [{"date": "2026-12-27", "fajr": "05:18", ...}, ...]}

Times are local to the machine running it, which is where the shell runs.
"""

import argparse
import json
import math
import sys
from datetime import date, datetime, timedelta, timezone

METHODS = {
    # name: (fajr angle, isha angle or None, isha minutes after maghrib, asr shadow factor)
    "egypt": (19.5, 17.5, None, 1.0),
    "mwl": (18.0, 17.0, None, 1.0),
    "umm_al_qura": (18.5, None, 90, 1.0),
    "isna": (15.0, 15.0, None, 1.0),
    "karachi": (18.0, 18.0, None, 1.0),
    "turkey": (18.0, 17.0, None, 1.0),
    "dubai": (18.2, 18.2, None, 1.0),
}

DEG = math.pi / 180.0


def julian_day(year, month, day):
    if month <= 2:
        year -= 1
        month += 12
    a = year // 100
    b = 2 - a + a // 4
    return math.floor(365.25 * (year + 4716)) + math.floor(30.6001 * (month + 1)) + day + b - 1524.5


def sun_position(jd):
    """Declination (degrees) and equation of time (minutes)."""
    d = jd - 2451545.0
    g = (357.529 + 0.98560028 * d) % 360.0
    q = (280.459 + 0.98564736 * d) % 360.0
    l = (q + 1.915 * math.sin(g * DEG) + 0.020 * math.sin(2 * g * DEG)) % 360.0
    e = 23.439 - 0.00000036 * d
    decl = math.degrees(math.asin(math.sin(e * DEG) * math.sin(l * DEG)))
    ra = math.degrees(math.atan2(math.cos(e * DEG) * math.sin(l * DEG), math.cos(l * DEG))) / 15.0
    ra = ra % 24
    eqt = (q / 15.0 - ra)
    if eqt > 12:
        eqt -= 24
    elif eqt < -12:
        eqt += 24
    return decl, eqt * 60.0


def sun_hour_angle(lat, decl, altitude):
    """Hour angle in hours for the sun reaching `altitude` degrees, or None if it never does."""
    cos_h = (math.sin(altitude * DEG) - math.sin(lat * DEG) * math.sin(decl * DEG)) / (
        math.cos(lat * DEG) * math.cos(decl * DEG)
    )
    if cos_h > 1 or cos_h < -1:
        return None
    return math.degrees(math.acos(cos_h)) / 15.0


def asr_hour_angle(lat, decl, factor):
    # The sun's altitude when a shadow is `factor` times an object's length:
    # arccot(factor + tan|lat - decl|).
    altitude = math.degrees(math.atan(1.0 / (factor + math.tan(abs(lat - decl) * DEG))))
    return sun_hour_angle(lat, decl, altitude)


def fmt(hours, tz_offset_hours):
    """Hours after local midnight -> 'HH:MM'."""
    if hours is None:
        return None
    minutes = int(round(hours * 60)) + int(round(tz_offset_hours * 60))
    minutes %= 24 * 60
    return "%02d:%02d" % (minutes // 60, minutes % 60)


def local_offset_hours(day):
    """The machine's UTC offset on that day, which follows daylight saving per day."""
    return datetime(day.year, day.month, day.day, 12).astimezone().utcoffset().total_seconds() / 3600.0


def times_for(day, lat, lon, method, tz_offset_hours=None):
    if tz_offset_hours is None:
        tz_offset_hours = local_offset_hours(day)
    fajr_angle, isha_angle, isha_minutes, asr_factor = METHODS[method]
    jd = julian_day(day.year, day.month, day.day) - lon / (15.0 * 24.0)
    decl, eqt = sun_position(jd)
    noon = 12.0 - lon / 15.0 - eqt / 60.0

    def at(altitude):
        ha = sun_hour_angle(lat, decl, altitude)
        return None if ha is None else noon - ha

    fajr = at(-fajr_angle)
    sunrise = at(-0.833)
    sunset = noon + sun_hour_angle(lat, decl, -0.833)
    asr_ha = asr_hour_angle(lat, decl, asr_factor)
    asr = None if asr_ha is None else noon + asr_ha
    maghrib = sunset
    if isha_angle is not None:
        isha = noon + sun_hour_angle(lat, decl, -isha_angle)
    elif isha_minutes is not None and sunset is not None:
        isha = sunset + isha_minutes / 60.0
    else:
        isha = None

    out = {"date": day.isoformat()}
    for key, value in (
        ("fajr", fajr),
        ("sunrise", sunrise),
        ("dhuhr", noon),
        ("asr", asr),
        ("maghrib", maghrib),
        ("isha", isha),
    ):
        out[key] = fmt(value, tz_offset_hours)
    return out


def main(argv):
    parser = argparse.ArgumentParser(description="Prayer times for a place")
    parser.add_argument("--lat", type=float, required=True)
    parser.add_argument("--lon", type=float, required=True)
    parser.add_argument("--city", default="")
    parser.add_argument("--method", default="egypt", choices=sorted(METHODS))
    parser.add_argument("--days", type=int, default=1, help="how many days from --start")
    parser.add_argument("--start", default="", help="YYYY-MM-DD, default today")
    parser.add_argument("--tz", default="", help="UTC offset in hours, default the machine's")
    args = parser.parse_args(argv)

    if args.tz:
        tz_offset = float(args.tz)
    else:
        # Per day, not once: a summer day and a winter day in the same city can differ by an hour.
        tz_offset = None

    if args.start:
        start = date.fromisoformat(args.start)
    else:
        start = date.today()

    days = [times_for(start + timedelta(days=i), args.lat, args.lon, args.method, tz_offset) for i in range(max(1, args.days))]
    json.dump({"city": args.city, "method": args.method, "days": days}, sys.stdout, ensure_ascii=False)
    sys.stdout.write("\n")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
