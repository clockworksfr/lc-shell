pragma Singleton

import QtQuick
import Quickshell
import qs.services

// Sunrise and sunset, computed locally (sunrise equation, ~1 min accuracy),
// and tonight's sky (no network): the moon's phase, and how close dawn or
// dusk is where the weather (or the theme schedule) is set. Without a place:
// no dawn, no dusk.
Singleton {
    id: root

    property date now: new Date()

    readonly property var place: {
        const s = Config.appearance.schedule ?? {};
        const p = Config.get("weather.location") ?? (s.latitude !== undefined ? s : null);
        return p && p.latitude !== undefined && p.longitude !== undefined ? p : null;
    }
    readonly property bool southern: (place?.latitude ?? 1) < 0
    readonly property var today: place ? times(now, place.latitude, place.longitude) : null

    // 0..1, 1 at sunrise / sunset, 0 an hour away from it.
    readonly property real dawn: near(today?.sunrise)
    readonly property real dusk: near(today?.sunset)

    // 0 new, 0.25 first quarter, 0.5 full, 0.75 last quarter: days since a
    // known new moon (2000-01-06 18:14 UTC) over the mean lunation.
    readonly property real moon: {
        const days = (now.getTime() - Date.UTC(2000, 0, 6, 18, 14)) / 86400000;
        const turns = days / 29.530588853;
        return turns - Math.floor(turns);
    }
    // moon.0 (new) to moon.7 (waning crescent); new, full and the quarters
    // last two days, the crescents and gibbous moons the rest.
    readonly property int moonName: {
        const quarter = Math.round(moon * 4);
        return Math.abs(moon - quarter / 4) < 1 / 29.53 ? (quarter % 4) * 2 : Math.floor(moon * 4) * 2 + 1;
    }

    function near(instant: var): real {
        return instant ? Math.max(0, 1 - Math.abs(now.getTime() - instant.getTime()) / 3600000) : 0;
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    function times(date: date, latitude: real, longitude: real): var {
        const rad = Math.PI / 180;
        // The local calendar day (its noon), not the current instant: the
        // Julian day turns at 12:00 UTC, which gave tomorrow's times every
        // afternoon (and so a dark theme in broad daylight).
        const noon = new Date(date.getFullYear(), date.getMonth(), date.getDate(), 12);
        const julianDate = noon.getTime() / 86400000 + 2440587.5;

        // Mean solar noon at this longitude (east positive).
        const n = Math.round(julianDate - 2451545.0 + longitude / 360);
        const meanNoon = n - longitude / 360;
        const anomaly = (357.5291 + 0.98560028 * meanNoon) % 360;
        const center = 1.9148 * Math.sin(anomaly * rad) + 0.02 * Math.sin(2 * anomaly * rad) + 0.0003 * Math.sin(3 * anomaly * rad);
        const eclipticLongitude = (anomaly + center + 180 + 102.9372) % 360;
        const transit = 2451545.0 + meanNoon + 0.0053 * Math.sin(anomaly * rad) - 0.0069 * Math.sin(2 * eclipticLongitude * rad);

        const declination = Math.asin(Math.sin(eclipticLongitude * rad) * Math.sin(23.4397 * rad));
        const cosHourAngle = (Math.sin(-0.833 * rad) - Math.sin(latitude * rad) * Math.sin(declination)) / (Math.cos(latitude * rad) * Math.cos(declination));

        // Polar day / night.
        if (cosHourAngle < -1)
            return { polar: "day" };
        if (cosHourAngle > 1)
            return { polar: "night" };

        const hourAngle = Math.acos(cosHourAngle) / rad;
        const toDate = julian => new Date((julian - 2440587.5) * 86400000);
        return {
            sunrise: toDate(transit - hourAngle / 360),
            sunset: toDate(transit + hourAngle / 360)
        };
    }
}
