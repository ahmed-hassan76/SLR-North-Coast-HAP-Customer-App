import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../data/home_sample_data.dart';

/// Swan Lake North Coast, km 197 Alexandria - Marsa Matrouh road
/// (Ras El Hekma). Approximate; adjust if needed.
const resortLatitude = 31.10;
const resortLongitude = 28.10;

/// A point just offshore, used for sea temperature and waves.
const _seaLatitude = 31.14;
const _seaLongitude = 28.10;

/// The part of the day the header sky shows.
enum DayPhase { morning, afternoon, golden, night }

/// Live weather for the resort, plus what the header needs to draw the sky.
class LiveWeather {
  const LiveWeather({
    required this.sea,
    required this.weatherCode,
    required this.cloudCover,
    required this.utcOffset,
    this.sunrise,
    this.sunset,
    this.isLive = false,
    this.updatedAt,
  });

  /// Shown until the first live update arrives, or when offline.
  factory LiveWeather.fallback() => const LiveWeather(
    sea: sampleSea,
    weatherCode: 0,
    cloudCover: 10,
    utcOffset: Duration(hours: 2),
  );

  final SeaConditions sea;

  /// WMO weather code from Open-Meteo.
  final int weatherCode;

  /// Cloud cover in percent.
  final int cloudCover;

  /// Resort's offset from UTC (Egypt time, including daylight saving).
  final Duration utcOffset;

  /// Today's sunrise and sunset in resort wall-clock time.
  final DateTime? sunrise;
  final DateTime? sunset;

  final bool isLive;

  /// When the live data was fetched (resort time), null for sample data.
  final DateTime? updatedAt;

  bool get isRainy =>
      (weatherCode >= 51 && weatherCode <= 67) ||
      (weatherCode >= 80 && weatherCode <= 82);
  bool get isStormy => weatherCode >= 95;
  bool get isFoggy => weatherCode == 45 || weatherCode == 48;

  /// Current time at the resort, whatever time zone the phone is in.
  DateTime get resortNow {
    final u = DateTime.now().toUtc().add(utcOffset);
    return DateTime(u.year, u.month, u.day, u.hour, u.minute, u.second);
  }

  /// Debug builds only: forces a part of the day to preview its look.
  static DayPhase? debugPhase;

  DayPhase get phase {
    if (debugPhase != null) return debugPhase!;
    final now = resortNow;
    final today = DateTime(now.year, now.month, now.day);
    final rise = sunrise ?? today.add(const Duration(hours: 6, minutes: 30));
    final set = sunset ?? today.add(const Duration(hours: 17));
    if (now.isBefore(rise.subtract(const Duration(minutes: 30))) ||
        !now.isBefore(set.add(const Duration(minutes: 40)))) {
      return DayPhase.night;
    }
    if (now.isBefore(rise.add(const Duration(minutes: 45))) ||
        !now.isBefore(set.subtract(const Duration(minutes: 60)))) {
      return DayPhase.golden; // sunrise or sunset light
    }
    return now.hour < 12 ? DayPhase.morning : DayPhase.afternoon;
  }
}

/// Fetches the resort's weather and sea conditions from Open-Meteo
/// (free, no API key) and refreshes them every 20 minutes.
class WeatherService extends ChangeNotifier {
  WeatherService._();
  static final instance = WeatherService._();

  static const _refreshEvery = Duration(minutes: 20);

  LiveWeather _current = LiveWeather.fallback();
  LiveWeather get current => _current;

  Timer? _timer;
  bool _loading = false;

  /// Starts fetching (once) and keeps the data fresh.
  void start() {
    if (_timer != null) return;
    refresh();
    _timer = Timer.periodic(_refreshEvery, (_) => refresh());
  }

  /// Debug builds only: steps morning → afternoon → sunset → night → real time.
  /// Returns a label for what is now shown.
  String cycleDebugPhase() {
    const order = [null, ...DayPhase.values];
    final i = order.indexOf(LiveWeather.debugPhase);
    LiveWeather.debugPhase = order[(i + 1) % order.length];
    notifyListeners();
    return switch (LiveWeather.debugPhase) {
      null => 'Real time of day',
      DayPhase.morning => 'Preview: morning',
      DayPhase.afternoon => 'Preview: afternoon',
      DayPhase.golden => 'Preview: sunset',
      DayPhase.night => 'Preview: night',
    };
  }

  Future<void> refresh() async {
    if (_loading) return;
    _loading = true;
    try {
      final results = await Future.wait([
        _getJson(
          Uri.https('api.open-meteo.com', '/v1/forecast', {
            'latitude': '$resortLatitude',
            'longitude': '$resortLongitude',
            'current':
                'temperature_2m,weather_code,cloud_cover,'
                'wind_speed_10m,wind_direction_10m',
            'daily': 'sunrise,sunset,uv_index_max',
            'timezone': 'Africa/Cairo',
            'forecast_days': '1',
          }),
        ),
        _getJson(
          Uri.https('marine-api.open-meteo.com', '/v1/marine', {
            'latitude': '$_seaLatitude',
            'longitude': '$_seaLongitude',
            'current': 'wave_height,sea_surface_temperature',
            'timezone': 'Africa/Cairo',
          }),
        ).catchError((Object _) => <String, dynamic>{}),
      ]);
      _current = _parse(results[0], results[1]);
      notifyListeners();
    } catch (e) {
      // Offline or service unavailable: keep the last known values.
      debugPrint('WeatherService: could not fetch live weather: $e');
    } finally {
      _loading = false;
    }
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final res = await http.get(uri).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  LiveWeather _parse(Map<String, dynamic> wx, Map<String, dynamic> marine) {
    final cur = wx['current'] as Map<String, dynamic>;
    final daily = wx['daily'] as Map<String, dynamic>;
    final offset = Duration(seconds: (wx['utc_offset_seconds'] as num).toInt());
    final seaCur = marine['current'] as Map<String, dynamic>? ?? const {};

    final air = (cur['temperature_2m'] as num).round();
    final code = (cur['weather_code'] as num).toInt();
    final clouds = (cur['cloud_cover'] as num?)?.round() ?? 0;
    final windKmh = (cur['wind_speed_10m'] as num).toDouble();
    final windDir = (cur['wind_direction_10m'] as num).toDouble();
    final waveM = (seaCur['wave_height'] as num?)?.toDouble();
    final seaT = (seaCur['sea_surface_temperature'] as num?)?.round();
    final uv = ((daily['uv_index_max'] as List).first as num?)?.round() ?? 0;
    final sunrise = DateTime.tryParse(
      (daily['sunrise'] as List).first as String,
    );
    final sunset = DateTime.tryParse((daily['sunset'] as List).first as String);

    final flag = _flagFor(waveM, windKmh, code);
    final u = DateTime.now().toUtc().add(offset);
    return LiveWeather(
      isLive: true,
      updatedAt: DateTime(u.year, u.month, u.day, u.hour, u.minute),
      weatherCode: code,
      cloudCover: clouds,
      utcOffset: offset,
      sunrise: sunrise,
      sunset: sunset,
      sea: SeaConditions(
        airTemp: air,
        condition: describeWeather(code),
        seaTemp: seaT ?? sampleSea.seaTemp,
        waves: waveM == null ? sampleSea.waves : _describeWaves(waveM),
        wind: '${_compass(windDir)} ${windKmh.round()} km/h',
        flag: flag,
        swimming: switch (flag) {
          BeachFlag.green => 'Safe to swim',
          BeachFlag.yellow => 'Swim with caution',
          BeachFlag.red => 'No swimming today',
        },
        swimmingSafe: flag == BeachFlag.green,
        sunset: sunset == null ? sampleSea.sunset : _clock(sunset),
        uvIndex: uv,
      ),
    );
  }
}

/// Beach flag from wave height, wind and storms.
BeachFlag _flagFor(double? waveM, double windKmh, int code) {
  final waves = waveM ?? 0.5;
  if (code >= 95 || waves >= 1.5 || windKmh >= 40) return BeachFlag.red;
  if (waves >= 0.8 || windKmh >= 25) return BeachFlag.yellow;
  return BeachFlag.green;
}

String describeWeather(int code) => switch (code) {
  0 => 'Clear',
  1 => 'Mostly clear',
  2 => 'Partly cloudy',
  3 => 'Overcast',
  45 || 48 => 'Foggy',
  >= 51 && <= 57 => 'Drizzle',
  >= 61 && <= 67 => 'Rain',
  >= 71 && <= 77 => 'Snow',
  >= 80 && <= 82 => 'Showers',
  >= 95 => 'Thunderstorm',
  _ => 'Fair',
};

String _describeWaves(double m) {
  final label = m < 0.5
      ? 'Calm'
      : m < 1.25
      ? 'Moderate'
      : 'Rough';
  return '$label · ${m.toStringAsFixed(1)} m';
}

String _compass(double deg) {
  const points = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
  return points[((deg % 360) / 45).round() % 8];
}

String clockLabel(DateTime t) => _clock(t);

String _clock(DateTime t) {
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
}
