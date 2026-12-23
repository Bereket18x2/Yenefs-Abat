import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:yenefs_abat/app_exports.dart';

// ═══════════════════════════════════════════════
// PRIEST / FIND A CHURCH SCREEN
// ═══════════════════════════════════════════════

// ═══════════════════════════════════════════════
// PREMIUM MAP — Find a Church / Explore
// Immersive full-screen map with glassmorphism UI
// ═══════════════════════════════════════════════

class PriestScreen extends StatefulWidget {
  final bool isDark;
  const PriestScreen({super.key, required this.isDark});
  @override
  State<PriestScreen> createState() => _PriestScreenState();
}

class _PriestScreenState extends State<PriestScreen> with TickerProviderStateMixin {
  static const LatLng _addis = LatLng(9.0227, 38.7468);
  static const Color _gold = Color(0xFFC9A84C);

  // A switch returning literal Icons.* constants, not a const-list index —
  // release builds' icon tree-shaker (ConstFinder) can fail to resolve
  // indexed access into a list even when the list itself is const,
  // especially inside a closure, which is what this replaced.
  IconData _mapStyleIcon(int i) {
    switch (i) {
      case 0: return Icons.map_rounded;
      case 1: return Icons.satellite_alt_rounded;
      case 2: return Icons.layers_rounded;
      default: return Icons.terrain_rounded;
    }
  }

  final MapController _map = MapController();
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  double? _lat, _lng;
  bool _locating = true;
  bool _busy = false;
  String _error = '';

  int _style = 0; // 0 standard · 1 satellite · 2 hybrid · 3 terrain
  double _rotation = 0;
  double _zoom = 13.5;
  LatLng _center = _addis;

  List<Map<String, dynamic>> _places = [];
  Map<String, dynamic>? _sel;
  String _activeCategory = 'church_eotc';

  bool _searchOpen = false;
  List<Map<String, dynamic>> _suggestions = [];
  List<String> _recents = [];
  List<Map<String, dynamic>> _favorites = [];
  int _request = 0;
  int _gps = 0;
  bool _exploring = false;
  DateTime? _lastSearch;
  AnimationController? _flight;

  // ── On-map route (free — OSRM, no Google Maps handoff) ──
  List<LatLng> _routePoints = [];
  bool _routing = false;
  double? _routeDistanceKm;
  int? _routeDurationMin;
  String? _routeError;


  late final AnimationController _pulse;

  static const List<Map<String, String>> _categories = [
    {'id': 'church_eotc', 'label': 'Churches', 'emoji': '⛪', 'type': 'church', 'keyword': 'Ethiopian Orthodox'},
  ];

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
    _loadSaved();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _initLocation();
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    _flight?.dispose();
    _map.dispose();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  // ── Persistence ──
  Future<void> _loadSaved() async {
    final prefs = await AccountPreferences.load();
    if (!mounted) return;
    setState(() {
      _recents = prefs.getStringList('map_recents') ?? [];
      final favRaw = prefs.getString('map_favorites');
      if (favRaw != null) {
        _favorites = (jsonDecode(favRaw) as List).map((e) => Map<String, dynamic>.from(e)).toList();
      }
    });
  }

  Future<void> _saveRecent(String q) async {
    if (q.trim().isEmpty) return;
    _recents.remove(q);
    _recents.insert(0, q);
    if (_recents.length > 8) _recents = _recents.sublist(0, 8);
    final prefs = await AccountPreferences.load();
    await prefs.setStringList('map_recents', _recents);
  }

  bool _isFav(Map<String, dynamic> p) =>
      _favorites.any((f) => f['place_id'] == p['place_id']);

  Future<void> _toggleFav(Map<String, dynamic> p) async {
    setState(() {
      if (_isFav(p)) {
        _favorites.removeWhere((f) => f['place_id'] == p['place_id']);
      } else {
        _favorites.insert(0, p);
      }
    });
    final prefs = await AccountPreferences.load();
    await prefs.setString('map_favorites', jsonEncode(_favorites));
  }

  // ── Location ──
  int _locFix = 0; // 0=retry gps · 1=open location settings · 2=open app settings
  Future<void> _initLocation() async {
    final gps = ++_gps;
    _exploring = false;
    setState(() { _locating = true; _error = ''; _locFix = 0; });
    bool current() => mounted && gps == _gps;
    LatLng? loaded;
    void showArea(LatLng area) {
      if (!current() || _exploring || _searchOpen || _sel != null) return;
      loaded = area;
      _map.move(area, 14.2);
      _loadCategory(_activeCategory, at: area);
    }
    void fallback(String message, int fix) {
      if (!current()) return;
      setState(() { _locating = false; _error = message; _locFix = fix; });
      if (loaded == null && !_exploring && !_searchOpen && _sel == null) {
        _loadCategory(_activeCategory, at: _map.camera.center);
      }
    }
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!current()) return;
      if (!enabled) { fallback('GPS off. Move the map and search this area.', 1); return; }
      var perm = await Geolocator.checkPermission();
      if (!current()) return;
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (!current()) return;
      if (perm != LocationPermission.always && perm != LocationPermission.whileInUse) {
        fallback('Location off. Move the map and search this area.', 2);
        return;
      }
      try {
        final last = await Geolocator.getLastKnownPosition().timeout(const Duration(milliseconds: 450));
        if (!current()) return;
        if (last != null && DateTime.now().difference(last.timestamp).abs() < const Duration(minutes: 15)) {
          showArea(LatLng(last.latitude, last.longitude));
        }
      } catch (_) { /* A fresh fix is still available. */ }
      if (!current()) return;
      final pos = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 5)));
      if (!current()) return;
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
        _locating = false;
        _computeDistances(_places);
      });
      final previous = loaded;
      if (previous == null || Geolocator.distanceBetween(previous.latitude, previous.longitude, pos.latitude, pos.longitude) > 500) {
        showArea(LatLng(pos.latitude, pos.longitude));
      }
    } catch (_) {
      fallback(loaded == null ? 'GPS unavailable. Search the visible area.' : 'Showing your last known area.', 0);
    }
  }

  // ── Networking (FREE: OpenStreetMap — no key, no billing) ──
  Future<String?> _httpGet(String url) => _requestBody(url);

  Future<String?> _requestBody(String url, {String? data}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    Future<String?> read() async {
      final req = await client.openUrl(data == null ? 'GET' : 'POST', Uri.parse(url));
      req.headers.set(HttpHeaders.userAgentHeader, 'YenefsAbat/1.1 (https://github.com/Bereket18x2/Yenefs-Abat)');
      if (data != null) {
        req.headers.contentType = ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8');
        req.write(data);
      }
      final response = await req.close();
      if (response.statusCode != 200) return null;
      return response.transform(utf8.decoder).join();
    }
    try {
      return await read().timeout(const Duration(seconds: 10));
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  void _apiProblem(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg), duration: const Duration(seconds: 4)));
  }

  void _computeDistances(List<Map<String, dynamic>> list) {
    if (_lat == null) return;
    for (final p in list) {
      p['dist'] = Geolocator.distanceBetween(_lat!, _lng!, p['lat'] as double, p['lng'] as double) / 1000;
    }
    list.sort((a, b) => ((a['dist'] as double?) ?? 99).compareTo((b['dist'] as double?) ?? 99));
  }

  // Nearby churches via Overpass (OpenStreetMap) — races two servers for speed
  Future<String?> _overpassFetch(String q) async {
    final data = 'data=${Uri.encodeComponent(q)}';
    final result = Completer<String?>();
    var remaining = 2;
    Future<void> fetch(String host) async {
      final body = await _requestBody('https://$host/api/interpreter', data: data);
      if (result.isCompleted) return;
      try {
        if (body != null) {
          final decoded = jsonDecode(body);
          if (decoded is Map && decoded['elements'] is List && decoded['remark'] == null) {
            result.complete(body);
            return;
          }
        }
      } catch (_) { /* Ignore malformed responses. */ }
      remaining -= 1;
      if (remaining == 0) result.complete(null);
    }
    unawaited(fetch('overpass-api.de'));
    Future<void>.delayed(const Duration(milliseconds: 1500), () async {
      if (!result.isCompleted && mounted) {
        await fetch('overpass.kumi.systems');
      } else if (!result.isCompleted) {
        result.complete(null);
      }
    });
    return result.future;
  }

  static const List<String> _eotcInclude = [
    'ኦርቶዶክስ','ተዋሕዶ','ተዋህዶ','ቅዱስ','ቅድስት','ማርያም','መድኃኔ','መድሃኔ','መድኀኔ','ሥላሴ','ስላሴ',
    'ሚካኤል','ገብርኤል','ጊዮርጊስ','ኪዳነ','ተክለ','አማኑኤል','ጽዮን','መስቀል','ላሊበላ','አቡነ','ኡራኤል','ሩፋኤል','አርሴማ','ዮሐንስ',
    'ደብረ','ልደታ','በዓታ','ቁስቋም','መንበረ','ጴጥሮስ','ጳውሎስ','እስጢፋኖስ','መርቆሬዎስ','ቂርቆስ','እየሱስ','ኢየሱስ','እግዚአብሔር','ፈለገ','ምሕረት','ቤተ ክርስቲያን','ቤተክርስቲያን',
    'ethiopian orthodox','tewahedo','tewahdo','medhane','medhani','medhanialem','kidane','selassie','silassie','selasse',
    'st. mary','st mary','mariam','maryam','michael','mikael','gabriel','giorgis','george','trinity','emmanuel','amanuel',
    'tsion','abune','cherkos','kirkos','urael','rufael','debre','lideta','estifanos','petros','paulos','markos','yohannes','eotc','orthodox'
  ];
  static const List<String> _eotcReject = [
    'protestant','pentecost','catholic','baptist','adventist','lutheran','anglican',
    'evangelical','jehovah','mormon','latter','mekane yesus','kale heywet','kale hiwot',
    'mulu wongel','full gospel','መካነ ኢየሱስ','ቃለ ህይወት','ሙሉ ወንጌል','ካቶሊክ','ፕሮቴስታንት','ጴንጤ','መስጊድ','mosque'
  ];

  Future<void> _loadCategory(String id, {LatLng? at}) async {
    final token = ++_request;
    final area = at ?? _map.camera.center;
    final lat = area.latitude, lng = area.longitude;
    setState(() { _busy = true; _activeCategory = id; _sel = null; });
    // Single fast query — all christian places of worship; EOTC filtering happens locally
    final q = '[out:json][timeout:15];'
        'nwr["amenity"="place_of_worship"]["religion"!~"^(muslim|jewish|buddhist|hindu)\$"](around:8000,$lat,$lng);'
        'out center 500;';
    final body = await _overpassFetch(q);
    if (!mounted || token != _request) return;
    if (body == null) {
      setState(() => _busy = false);
      _apiProblem('Church search unavailable. Tap Search this area to retry.');
      return;
    }
    try {
      final data = jsonDecode(body) as Map<String, dynamic>;
      final elements = data['elements'] as List? ?? [];
      final list = <Map<String, dynamic>>[];
      final seen = <String>{};
      for (final el in elements) {
        double? elat, elng;
        if (el['type'] == 'node') {
          elat = (el['lat'] as num?)?.toDouble();
          elng = (el['lon'] as num?)?.toDouble();
        } else if (el['center'] != null) {
          elat = (el['center']['lat'] as num?)?.toDouble();
          elng = (el['center']['lon'] as num?)?.toDouble();
        }
        if (elat == null || elng == null) continue;
        final tags = (el['tags'] as Map?) ?? {};
        final nameAm = (tags['name:am'] ?? '').toString().trim();
        final nameAny = (tags['name'] ?? tags['name:en'] ?? '').toString().trim();
        final name = nameAm.isNotEmpty ? nameAm : nameAny;
        if (name.isEmpty) continue; // exact names only
        final religion = (tags['religion'] ?? '').toString().toLowerCase();
        if (religion.isNotEmpty && religion != 'christian') continue;
        final denom = (tags['denomination'] ?? '').toString().toLowerCase();
        final lowName = ('$nameAny $nameAm').toLowerCase();
        bool rejected = false;
        for (final r in _eotcReject) {
          if (denom.contains(r) || lowName.contains(r)) { rejected = true; break; }
        }
        if (rejected) continue;
        bool included = denom.contains('ethiopian') || denom.contains('tewahedo') || denom.contains('orthodox');
        if (!included) {
          for (final k in _eotcInclude) {
            if (lowName.contains(k) || (nameAm + nameAny).contains(k)) { included = true; break; }
          }
        }
        if (!included) continue;
        final id2 = '${el['type']}${el['id']}';
        if (seen.contains(id2)) continue;
        seen.add(id2);
        list.add({
          'place_id': id2,
          'name': name,
          'sub': nameAm.isNotEmpty && nameAny.isNotEmpty && nameAm != nameAny ? nameAny : 'Ethiopian Orthodox Tewahedo',
          'lat': elat,
          'lng': elng,
          'rating': null, 'ratings': null, 'open': null,
        });
      }
      _computeDistances(list);
      setState(() { _places = list; _busy = false; });
      if (list.isEmpty) _apiProblem('No churches found nearby on the map data');
    } catch (_) {
      setState(() => _busy = false);
      _apiProblem('Could not read church data');
    }
  }

  // Text search via Nominatim (OpenStreetMap)
  Future<List<Map<String, dynamic>>> _nominatim(String q) async {
    final lat = _map.camera.center.latitude, lng = _map.camera.center.longitude;
    final url = 'https://nominatim.openstreetmap.org/search'
        '?q=${Uri.encodeComponent(q)}'
        '&format=json&limit=8&addressdetails=0&accept-language=am,en'
        '&viewbox=${lng - 0.35},${lat + 0.35},${lng + 0.35},${lat - 0.35}';
    final body = await _httpGet(url);
    if (body == null) throw const FormatException();
    try {
      final data = jsonDecode(body) as List;
      final list = <Map<String, dynamic>>[];
      for (final r in data) {
        final dn = (r['display_name'] as String? ?? '');
        final parts = dn.split(',');
        list.add({
          'place_id': 'nom${r['place_id']}',
          'name': parts.isNotEmpty ? parts.first.trim() : dn,
          'sub': parts.length > 1 ? parts.sublist(1).join(',').trim() : '',
          'lat': double.parse(r['lat'] as String),
          'lng': double.parse(r['lon'] as String),
          'rating': null,
          'ratings': null,
          'open': null,
        });
      }
      _computeDistances(list);
      return list;
    } catch (_) {
      return [];
    }
  }

  Future<void> _runSearch(String q) async {
    if (q.trim().isEmpty) return;
    final now = DateTime.now();
    if (_lastSearch != null && now.difference(_lastSearch!) < const Duration(seconds: 1)) return;
    _lastSearch = now;
    _exploring = true;
    final token = ++_request;
    setState(() => _busy = true);
    final List<Map<String, dynamic>> list;
    try {
      list = await _nominatim(q);
    } catch (_) {
      if (!mounted || token != _request) return;
      setState(() => _busy = false);
      _apiProblem('Search unavailable. Check your connection and try again.');
      return;
    }
    if (!mounted || token != _request) return;
    setState(() {
      _busy = false;
      _suggestions = [];
      _searchOpen = false;
      if (list.isNotEmpty) _places = list;
    });
    _searchFocus.unfocus();
    await _saveRecent(q);
    if (!mounted || token != _request) return;
    if (list.isNotEmpty) {
      final first = list.first;
      _flyTo(LatLng(first['lat'] as double, first['lng'] as double), 15.0);
      setState(() => _sel = first);
    } else {
      _apiProblem('Nothing found for "$q" — try a different name');
    }
  }

  void _onSearchChanged(String q) {
    _exploring = true;
    final term = q.trim().toLowerCase();
    final local = <String,Map<String,dynamic>>{};
    if (term.isNotEmpty) {
      for (final p in [..._favorites, ..._places]) {
        if ('${p['name']} ${p['sub']}'.toLowerCase().contains(term)) {
          local[p['place_id'].toString()] = p;
        }
      }
    }
    setState(() => _suggestions = local.values.take(6).toList());
  }

  // ── Camera ──
  void _flyTo(LatLng dest, double destZoom) {
    final cam = _map.camera;
    final latT = Tween<double>(begin: cam.center.latitude, end: dest.latitude);
    final lngT = Tween<double>(begin: cam.center.longitude, end: dest.longitude);
    final zT = Tween<double>(begin: cam.zoom, end: destZoom);
    _flight?.dispose();
    final ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
    _flight = ctrl;
    final anim = CurvedAnimation(parent: ctrl, curve: Curves.easeInOutCubic);
    ctrl.addListener(() {
      _map.move(LatLng(latT.evaluate(anim), lngT.evaluate(anim)), zT.evaluate(anim));
    });

    ctrl.forward();
  }

  void _resetNorth() {
    final cam = _map.camera;
    final rT = Tween<double>(begin: cam.rotation, end: 0);
    final ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
    final anim = CurvedAnimation(parent: ctrl, curve: Curves.easeOutCubic);
    ctrl.addListener(() => _map.rotate(rT.evaluate(anim)));
    anim.addStatusListener((s) { if (s == AnimationStatus.completed) ctrl.dispose(); });
    ctrl.forward();
  }

  void _selectPlace(Map<String, dynamic> p) {
    _exploring = true;
    ++_request;
    _busy = false;
    if (_sel != null && _sel!['place_id'] != p['place_id']) _clearRoute();
    setState(() => _sel = p);
    maybeUnlockAchievement(context, 'found_church', widget.isDark);
    _flyTo(LatLng(p['lat'] as double, p['lng'] as double), math.max(_zoom, 15.5));
  }

  Future<void> _openDirections(Map<String, dynamic> p) async {
    final lat = p['lat'], lng = p['lng'];
    final app = Uri.parse('google.navigation:q=$lat,$lng&mode=d');
    final web = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving');
    if (await canLaunchUrl(app)) {
      await launchUrl(app, mode: LaunchMode.externalApplication);
    } else {
      await launchUrl(web, mode: LaunchMode.externalApplication);
    }
  }

  // ── On-map route drawing — free, OSRM public router, stays inside the app ──
  void _clearRoute() {
    setState(() { _routePoints = []; _routeDistanceKm = null; _routeDurationMin = null; _routeError = null; });
  }

  Future<void> _showRoute(Map<String, dynamic> p) async {
    if (_lat == null || _lng == null) {
      setState(() => _routeError = 'Turn on location to draw a route.');
      return;
    }
    final from = LatLng(_lat!, _lng!);
    final to = LatLng(p['lat'] as double, p['lng'] as double);
    setState(() { _routing = true; _routeError = null; });
    try {
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 15);
      final uri = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${from.longitude},${from.latitude};${to.longitude},${to.latitude}'
        '?overview=full&geometries=geojson',
      );
      final req = await client.getUrl(uri);
      final resp = await req.close();
      final body = await resp.transform(const Utf8Decoder()).join();
      client.close();
      if (resp.statusCode != 200) {
        setState(() { _routing = false; _routeError = 'Could not fetch a route right now.'; });
        return;
      }
      final data = jsonDecode(body) as Map<String, dynamic>;
      final routes = data['routes'] as List?;
      if (routes == null || routes.isEmpty) {
        setState(() { _routing = false; _routeError = 'No route found to this church.'; });
        return;
      }
      final route = routes.first as Map<String, dynamic>;
      final coords = (route['geometry']['coordinates'] as List)
          .map((c) => LatLng((c as List)[1] as double, c[0] as double))
          .toList();
      if (!mounted) return;
      setState(() {
        _routePoints = coords;
        _routeDistanceKm = (route['distance'] as num) / 1000.0;
        _routeDurationMin = ((route['duration'] as num) / 60).round();
        _routing = false;
      });
      _fitRoute(from, to);
    } catch (e) {
      if (!mounted) return;
      setState(() { _routing = false; _routeError = 'Network error — could not draw route.'; });
    }
  }

  void _fitRoute(LatLng from, LatLng to) {
    final bounds = LatLngBounds.fromPoints([from, to]);
    _map.fitCamera(CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.fromLTRB(60, 220, 60, 260)));
  }

  Future<void> _sharePlace(Map<String, dynamic> p) async {
    final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=${p['lat']},${p['lng']}');
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  Future<void> _openInGoogleMaps() async {
    final lat = _lat ?? _addis.latitude, lng = _lng ?? _addis.longitude;
    final url = Uri.parse('https://www.google.com/maps/search/Ethiopian+Orthodox+Church/@$lat,$lng,14z');
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  void _showNearbyList() {
    final dark = widget.isDark;
    final onGlass = dark ? Colors.white : const Color(0xFF15130E);
    final muted = dark ? Colors.white60 : Colors.black54;
    bool kicked = false;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
        if (_places.isEmpty && !_busy && !kicked) {
          kicked = true;
          _loadCategory('church_eotc').then((_) { if (ctx.mounted) setSheet(() {}); });
        }
        return Padding(
          padding: const EdgeInsets.all(12),
          child: _glass(dark,
            radius: BorderRadius.circular(26),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Center(child: Container(width: 38, height: 4,
                  decoration: BoxDecoration(color: onGlass.withAlpha(60), borderRadius: BorderRadius.circular(3)))),
                const SizedBox(height: 14),
                Row(children: [
                  const Text('⛪', style: TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Churches near you', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: onGlass))),
                  if (_places.isNotEmpty)
                    Text('${_places.length} found', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: _gold)),
                ]),
                const SizedBox(height: 6),
                if (_busy)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 30),
                    child: Center(child: Column(children: [
                      const CircularProgressIndicator(color: _gold),
                      const SizedBox(height: 12),
                      Text('Searching nearby churches…', style: TextStyle(color: muted, fontSize: 13)),
                    ])),
                  )
                else if (_places.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: Column(children: [
                      Text('Could not load churches.', style: TextStyle(color: muted, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text('Check your internet connection and retry.', style: TextStyle(color: muted, fontSize: 11.5)),
                      const SizedBox(height: 14),
                      GestureDetector(
                        onTap: () {
                          _loadCategory('church_eotc').then((_) { if (ctx.mounted) setSheet(() {}); });
                          setSheet(() {});
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFFE3C878), _gold]),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text('Retry', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                        ),
                      ),
                    ])),
                  )
                else
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.55),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _places.length > 30 ? 30 : _places.length,
                      itemBuilder: (_, i) {
                        final p = _places[i];
                        final d = p['dist'] as double?;
                        return InkWell(
                          onTap: () { Navigator.pop(ctx); _selectPlace(p); },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            child: Row(children: [
                              Container(
                                width: 42, height: 42,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(colors: [Color(0xFFE3C878), _gold]),
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: const Center(child: Text('⛪', style: TextStyle(fontSize: 20))),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(p['name'] as String, maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: onGlass, fontSize: 13.5, fontWeight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Row(children: [
                                  if (d != null) ...[
                                    Icon(Icons.near_me_rounded, size: 11, color: _gold),
                                    const SizedBox(width: 3),
                                    Text('${d.toStringAsFixed(1)} km', style: TextStyle(color: _gold, fontSize: 11, fontWeight: FontWeight.w700)),
                                    const SizedBox(width: 8),
                                  ],
                                  if ((p['sub'] as String? ?? '').isNotEmpty)
                                    Expanded(child: Text(p['sub'] as String, maxLines: 1, overflow: TextOverflow.ellipsis,
                                      style: TextStyle(color: muted, fontSize: 11))),
                                ]),
                              ])),
                              GestureDetector(
                                onTap: () { Navigator.pop(ctx); _openDirections(p); },
                                child: Container(
                                  width: 38, height: 38,
                                  decoration: BoxDecoration(color: _gold.withAlpha(45), borderRadius: BorderRadius.circular(12)),
                                  child: Icon(Icons.directions_rounded, color: _gold, size: 19),
                                ),
                              ),
                            ]),
                          ),
                        );
                      },
                    ),
                  ),
              ]),
            ),
          ),
        );
      }),
    );
  }

  // ── Derived ──
  String _scaleLabel() {
    final mpp = 156543.03392 * math.cos(_center.latitude * math.pi / 180) / math.pow(2, _zoom);
    final target = mpp * 80; // ~80px bar
    const steps = [10, 20, 50, 100, 200, 500, 1000, 2000, 5000, 10000, 20000, 50000];
    num best = steps.first;
    for (final s in steps) { if (s <= target) best = s; }
    return best >= 1000 ? '${(best / 1000).toStringAsFixed(0)} km' : '$best m';
  }

  double _scaleWidth() {
    final mpp = 156543.03392 * math.cos(_center.latitude * math.pi / 180) / math.pow(2, _zoom);
    final target = mpp * 80;
    const steps = [10, 20, 50, 100, 200, 500, 1000, 2000, 5000, 10000, 20000, 50000];
    num best = steps.first;
    for (final s in steps) { if (s <= target) best = s; }
    return (best / mpp).clamp(30, 140).toDouble();
  }

  String _eta(Map<String, dynamic> p) {
    final d = (p['dist'] as double?) ?? 0;
    final walk = (d / 4.5 * 60).round();
    final drive = math.max(1, (d / 28 * 60).round());
    return '🚶 $walk min  ·  🚗 $drive min';
  }

  // ══════════════════ UI ══════════════════
  @override
  Widget build(BuildContext context) {
    final dark = widget.isDark;
    final onGlass = dark ? Colors.white : const Color(0xFF15130E);
    final muted = dark ? Colors.white60 : Colors.black54;

    return Scaffold(
      backgroundColor: dark ? const Color(0xFF0D0B08) : const Color(0xFFF3EFE7),
      body: Stack(children: [
        // ── MAP ──
        Positioned.fill(
          child: FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: _addis,
              initialZoom: 13.5,
              minZoom: 3,
              maxZoom: 19,
              interactionOptions: const InteractionOptions(flags: InteractiveFlag.all),
              onTap: (_, _) { _clearRoute(); setState(() { _sel = null; _searchOpen = false; }); _searchFocus.unfocus(); },
              onPositionChanged: (_, gesture) { if (gesture) { _exploring = true; _flight?.stop(); } },
              onMapEvent: (e) {
                final cam = _map.camera;
                final r = cam.rotation, z = cam.zoom;
                if ((r - _rotation).abs() > 1.0 || (z - _zoom).abs() > 0.15 ||
                    (cam.center.latitude - _center.latitude).abs() > 0.004 ||
                    (cam.center.longitude - _center.longitude).abs() > 0.004) {
                  setState(() { _rotation = r; _zoom = z; _center = cam.center; });
                }
              },
            ),
            children: [
              // Base tiles per style — free OpenStreetMap tiles (no API key).
              // CARTO's basemaps.cartocdn.com tiles started requiring a key;
              // OSM's own tile server needs none. Dark mode reuses the same
              // OSM tiles under a ColorFiltered invert matrix rather than a
              // separate dark tile source (OpenFreeMap's hosted style was
              // tried and confirmed 404ing for raster XYZ requests — it only
              // serves vector/MapLibre tiles, not plain PNGs).
              if (_style == 0)
                dark
                    ? ColorFiltered(
                        colorFilter: const ColorFilter.matrix(<double>[
                          -1, 0, 0, 0, 255,
                          0, -1, 0, 0, 255,
                          0, 0, -1, 0, 255,
                          0, 0, 0, 1, 0,
                        ]),
                        child: TileLayer(
                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          subdomains: const [],
                          keepBuffer: 6,
                          panBuffer: 2,
                          userAgentPackageName: 'com.yenefsabat.yenefs_abat',
                        ),
                      )
                    : TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        subdomains: const [],
                        keepBuffer: 6,
                        panBuffer: 2,
                        userAgentPackageName: 'com.yenefsabat.yenefs_abat',
                      ),
              if (_style == 1 || _style == 2)
                TileLayer(
                  urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                  keepBuffer: 6,
                  panBuffer: 2,
                  userAgentPackageName: 'com.yenefsabat.yenefs_abat',
                ),
              // Hybrid (style 2) used to overlay a CARTO "labels only" tile
              // on top of the satellite imagery. That overlay is removed
              // rather than swapped for OSM tiles — OSM's basemap isn't a
              // labels-only layer, so stacking it here would paint an
              // opaque street map over the satellite imagery instead of
              // just place names. The imagery alone still gives enough
              // context, matching Satellite style.
              if (_style == 3)
                TileLayer(
                  urlTemplate: 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
                  subdomains: const ['a', 'b', 'c'],
                  keepBuffer: 6,
                  panBuffer: 2,
                  userAgentPackageName: 'com.yenefsabat.yenefs_abat',
                ),

              if (_routePoints.isNotEmpty)
                PolylineLayer(polylines: [
                  Polyline(points: _routePoints, strokeWidth: 5, color: _gold, borderColor: Colors.white, borderStrokeWidth: 1.5),
                ]),

              MarkerLayer(markers: [
                // Pulsing user dot
                if (_lat != null)
                  Marker(
                    point: LatLng(_lat!, _lng!),
                    width: 70, height: 70,
                    child: AnimatedBuilder(
                      animation: _pulse,
                      builder: (_, _) {
                        final t = _pulse.value;
                        return Stack(alignment: Alignment.center, children: [
                          Container(
                            width: 26 + 40 * t, height: 26 + 40 * t,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF2E7CF6).withAlpha(((1 - t) * 70).round()),
                            ),
                          ),
                          Container(
                            width: 22, height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF2E7CF6),
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: [BoxShadow(color: Colors.black.withAlpha(90), blurRadius: 8, offset: const Offset(0, 2))],
                            ),
                          ),
                        ]);
                      },
                    ),
                  ),
                // Place markers
                ..._places.take(60).map((p) {
                  final sel = identical(_sel, p) || (_sel != null && _sel!['place_id'] == p['place_id']);
                  final emoji = _categories.firstWhere((c) => c['id'] == _activeCategory, orElse: () => _categories.first)['emoji']!;
                  return Marker(
                    point: LatLng(p['lat'] as double, p['lng'] as double),
                    width: sel ? 64 : 46,
                    height: sel ? 80 : 58,
                    alignment: Alignment.bottomCenter,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _selectPlace(p),
                      child: AnimatedScale(
                        scale: sel ? 1.0 : 0.92,
                        duration: const Duration(milliseconds: 180),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Container(
                            width: sel ? 54 : 40, height: sel ? 54 : 40,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft, end: Alignment.bottomRight,
                                colors: [Color(0xFFE3C878), _gold, Color(0xFF9C7E2E)],
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: sel ? 3 : 2.4),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withAlpha(140), blurRadius: 10, offset: const Offset(0, 5)),
                                if (sel) BoxShadow(color: _gold.withAlpha(140), blurRadius: 18, spreadRadius: 2),
                              ],
                            ),
                            child: Center(child: Text(emoji, style: TextStyle(fontSize: sel ? 26 : 19))),
                          ),
                          Container(
                            width: sel ? 6 : 5, height: sel ? 15 : 11,
                            decoration: BoxDecoration(
                              color: const Color(0xFF9C7E2E),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  );
                }),
              ]),
            ],
          ),
        ),

        // ── TOP: search + categories ──
        SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: _glass(dark,
                radius: BorderRadius.circular(26),
                child: Row(children: [
                  const SizedBox(width: 14),
                  Icon(Icons.search_rounded, color: _gold, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      focusNode: _searchFocus,
                      onTap: () => setState(() => _searchOpen = true),
                      onChanged: _onSearchChanged,
                      onSubmitted: _runSearch,
                      textInputAction: TextInputAction.search,
                      style: TextStyle(color: onGlass, fontSize: 14.5, fontWeight: FontWeight.w500),
                      decoration: InputDecoration(
                        hintText: 'Search churches, places…',
                        hintStyle: TextStyle(color: muted, fontSize: 14),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),
                  if (_searchCtrl.text.isNotEmpty)
                    GestureDetector(
                      onTap: () { _searchCtrl.clear(); setState(() => _suggestions = []); },
                      child: Padding(padding: const EdgeInsets.all(6), child: Icon(Icons.close_rounded, color: muted, size: 19)),
                    ),
                  const SizedBox(width: 10),
                ]),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: [
                  ..._categories.map((c) {
                    final active = c['id'] == _activeCategory;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () {
                          _exploring = true;
                          _searchFocus.unfocus();
                          setState(() { _searchOpen = false; _error = ''; });
                          _loadCategory(c['id']!);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: active ? _gold : (dark ? Colors.black : Colors.white).withAlpha(dark ? 150 : 190),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: active ? _gold : (dark ? Colors.white24 : Colors.black12), width: 0.7),
                            boxShadow: [BoxShadow(color: Colors.black.withAlpha(30), blurRadius: 8, offset: const Offset(0, 3))],
                          ),
                          child: Row(children: [
                            Text(c['emoji']!, style: const TextStyle(fontSize: 14)),
                            const SizedBox(width: 6),
                            Text('Search this area', style: TextStyle(
                              fontSize: 12.5, fontWeight: FontWeight.w700,
                              color: active ? const Color(0xFF301D12) : onGlass,
                            )),
                          ]),
                        ),
                      ),
                    );
                  }),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: _showNearbyList,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: (dark ? Colors.black : Colors.white).withAlpha(dark ? 150 : 190),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: dark ? Colors.white24 : Colors.black12, width: 0.7),
                        ),
                        child: Row(children: [
                          Icon(Icons.format_list_bulleted_rounded, size: 15, color: _gold),
                          const SizedBox(width: 6),
                          Text('Nearby', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: onGlass)),
                        ]),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: _showFavorites,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: (dark ? Colors.black : Colors.white).withAlpha(dark ? 150 : 190),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: dark ? Colors.white24 : Colors.black12, width: 0.7),
                        ),
                        child: Row(children: [
                          const Text('⭐', style: TextStyle(fontSize: 14)),
                          const SizedBox(width: 6),
                          Text('Saved', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: onGlass)),
                        ]),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: _openInGoogleMaps,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF4285F4), Color(0xFF2E7CF6)]),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [BoxShadow(color: const Color(0xFF2E7CF6).withAlpha(90), blurRadius: 10, offset: const Offset(0, 3))],
                        ),
                        child: const Row(children: [
                          Icon(Icons.map_rounded, size: 15, color: Colors.white),
                          SizedBox(width: 6),
                          Text('Open in Google Maps', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.white)),
                        ]),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Suggestions / recents panel
            if (_searchOpen && (_suggestions.isNotEmpty || (_recents.isNotEmpty && _searchCtrl.text.isEmpty)))
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: _glass(dark,
                  radius: BorderRadius.circular(20),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    if (_suggestions.isEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Row(children: [
                          Icon(Icons.history_rounded, size: 15, color: muted),
                          const SizedBox(width: 8),
                          Text('RECENT', style: TextStyle(fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w800, color: muted)),
                        ]),
                      ),
                      ..._recents.take(5).map((r) => InkWell(
                        onTap: () { _searchCtrl.text = r; _runSearch(r); },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                          child: Row(children: [
                            Icon(Icons.north_west_rounded, size: 15, color: muted),
                            const SizedBox(width: 12),
                            Expanded(child: Text(r, style: TextStyle(color: onGlass, fontSize: 13.5))),
                          ]),
                        ),
                      )),
                    ] else
                      ..._suggestions.map((s) => InkWell(
                        onTap: () {
                          _searchCtrl.text = s['name'] as String;
                          setState(() { _places = [s]; _suggestions = []; _searchOpen = false; });
                          _searchFocus.unfocus();
                          _saveRecent(s['name'] as String);
                          _selectPlace(s);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          child: Row(children: [
                            Container(
                              width: 34, height: 34,
                              decoration: BoxDecoration(color: _gold.withAlpha(40), borderRadius: BorderRadius.circular(10)),
                              child: Icon(Icons.place_rounded, color: _gold, size: 18),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(s['name'] as String, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: onGlass, fontSize: 13.5, fontWeight: FontWeight.w600)),
                              if ((s['sub'] as String).isNotEmpty)
                                Text(s['sub'] as String, maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: muted, fontSize: 11.5)),
                            ])),
                            if (s['dist'] != null)
                              Text('${(s['dist'] as double).toStringAsFixed(1)} km',
                                style: TextStyle(color: _gold, fontSize: 11.5, fontWeight: FontWeight.w700)),
                          ]),
                        ),
                      )),
                    const SizedBox(height: 6),
                  ]),
                ),
              ),
          ]),
        ),

        // ── RIGHT controls ──
        Positioned(
          right: 12,
          top: MediaQuery.of(context).padding.top + 116,
          child: Column(children: [
            if (_rotation.abs() > 2) ...[
              _fab(dark, onTap: _resetNorth, child: Transform.rotate(
                angle: -_rotation * math.pi / 180,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('N', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: const Color(0xFFD64541))),
                  Icon(Icons.navigation_rounded, size: 14, color: onGlass),
                ]),
              )),
              const SizedBox(height: 10),
            ],
            _fab(dark, onTap: _showLayers, child: Icon(Icons.layers_rounded, color: onGlass, size: 21)),
            const SizedBox(height: 10),
            _fab(dark, onTap: () {
              if (_lat != null) { _flyTo(LatLng(_lat!, _lng!), 15.2); } else { _initLocation(); }
            }, child: Icon(Icons.my_location_rounded, color: _gold, size: 21)),
            const SizedBox(height: 10),
            _fab(dark, onTap: () => _flyTo(_center, math.min(19, _zoom + 1)),
              child: Icon(Icons.add_rounded, color: onGlass, size: 23)),
            const SizedBox(height: 10),
            _fab(dark, onTap: () => _flyTo(_center, math.max(3, _zoom - 1)),
              child: Icon(Icons.remove_rounded, color: onGlass, size: 23)),
          ]),
        ),

        // ── Scale + attribution ──
        Positioned(
          left: 14,
          bottom: (_sel != null ? 196 : 22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: (dark ? Colors.black : Colors.white).withAlpha(140),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(_scaleLabel(), style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: onGlass)),
                const SizedBox(height: 2),
                Container(width: _scaleWidth(), height: 2.5,
                  decoration: BoxDecoration(color: onGlass, borderRadius: BorderRadius.circular(2))),
              ]),
            ),
            const SizedBox(height: 4),
            Text('© OpenStreetMap contributors · Esri',
              style: TextStyle(fontSize: 8.5, color: (dark ? Colors.white : Colors.black).withAlpha(110))),
          ]),
        ),

        // ── Busy indicator ──
        if (_busy)
          Positioned(
            top: MediaQuery.of(context).padding.top + 118,
            left: 0, right: 0,
            child: Center(child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: (dark ? Colors.black : Colors.white).withAlpha(200),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withAlpha(40), blurRadius: 10)],
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: _gold)),
                const SizedBox(width: 10),
                Text('Finding places…', style: TextStyle(fontSize: 12, color: onGlass, fontWeight: FontWeight.w600)),
              ]),
            )),
          ),

        // ── Locating pill (non-blocking) ──
        if (_locating && !_searchOpen)
          Positioned(
            top: MediaQuery.of(context).padding.top + 160,
            left: 0, right: 0,
            child: IgnorePointer(child: Center(child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: (dark ? Colors.black : Colors.white).withAlpha(210),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [BoxShadow(color: Colors.black.withAlpha(50), blurRadius: 12)],
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2, color: _gold)),
                const SizedBox(width: 10),
                Text('Finding you…', style: TextStyle(color: onGlass, fontWeight: FontWeight.w600, fontSize: 12.5)),
              ]),
            ))),
          ),

        // ── Error toast ──
        if (_error.isNotEmpty && !_locating)
          Positioned(
            left: 14, right: 14, bottom: 30,
            child: _glass(dark,
              radius: BorderRadius.circular(18),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  Icon(Icons.location_off_rounded, color: const Color(0xFFD64541), size: 22),
                  const SizedBox(width: 12),
                  Expanded(child: Text(_error, style: TextStyle(color: onGlass, fontSize: 13))),
                  GestureDetector(
                    onTap: () async {
                      if (_locFix == 1) {
                        await Geolocator.openLocationSettings();
                      } else if (_locFix == 2) {
                        await Geolocator.openAppSettings();
                      }
                      _initLocation();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(12)),
                      child: Text(_locFix == 0 ? 'Retry' : 'Open Settings',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                    ),
                  ),
                ]),
              ),
            ),
          ),

        // ── Place detail sheet ──
        AnimatedPositioned(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          left: 12, right: 12,
          bottom: _sel != null ? 14 : -260,
          child: _sel == null ? const SizedBox() : _glass(dark,
            radius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Center(child: Container(width: 38, height: 4,
                  decoration: BoxDecoration(color: muted.withAlpha(90), borderRadius: BorderRadius.circular(3)))),
                const SizedBox(height: 10),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 50, height: 50,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFE3C878), _gold]),
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [BoxShadow(color: _gold.withAlpha(90), blurRadius: 12, offset: const Offset(0, 4))],
                    ),
                    child: Center(child: Text(
                      _categories.firstWhere((c) => c['id'] == _activeCategory, orElse: () => _categories.first)['emoji']!,
                      style: const TextStyle(fontSize: 25))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_sel!['name'] as String, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: onGlass, height: 1.2)),
                    const SizedBox(height: 3),
                    if ((_sel!['sub'] as String? ?? '').isNotEmpty)
                      Text(_sel!['sub'] as String, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: muted)),
                    const SizedBox(height: 5),
                    Row(children: [
                      if (_sel!['rating'] != null) ...[
                        Icon(Icons.star_rounded, size: 15, color: const Color(0xFFF2B01E)),
                        const SizedBox(width: 3),
                        Text((_sel!['rating'] as double).toStringAsFixed(1),
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: onGlass)),
                        if (_sel!['ratings'] != null)
                          Text(' (${_sel!['ratings']})', style: TextStyle(fontSize: 11, color: muted)),
                        const SizedBox(width: 10),
                      ],
                      if (_sel!['dist'] != null)
                        Text('${(_sel!['dist'] as double).toStringAsFixed(1)} km',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _gold)),
                      if (_sel!['open'] == true) ...[
                        const SizedBox(width: 10),
                        Text('Open', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: const Color(0xFF3CA55C))),
                      ] else if (_sel!['open'] == false) ...[
                        const SizedBox(width: 10),
                        Text('Closed', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: const Color(0xFFD64541))),
                      ],
                    ]),
                  ])),
                  GestureDetector(
                    onTap: () => _toggleFav(_sel!),
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: _isFav(_sel!) ? _gold.withAlpha(50) : muted.withAlpha(25),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        favIcon(_isFav(_sel!)),
                        color: _isFav(_sel!) ? _gold : muted, size: 22),
                    ),
                  ),
                ]),
                if (_sel!['dist'] != null) ...[
                  const SizedBox(height: 8),
                  Text(_eta(_sel!), style: TextStyle(fontSize: 11.5, color: muted, fontWeight: FontWeight.w600)),
                ],
                if (_routePoints.isNotEmpty && _routeDistanceKm != null) ...[
                  const SizedBox(height: 8),
                  Row(children: [
                    Icon(Icons.route_rounded, size: 14, color: _gold),
                    const SizedBox(width: 5),
                    Text('${_routeDistanceKm!.toStringAsFixed(1)} km on the map · ~$_routeDurationMin min',
                      style: TextStyle(fontSize: 11.5, color: _gold, fontWeight: FontWeight.w700)),
                  ]),
                ],
                if (_routeError != null) ...[
                  const SizedBox(height: 8),
                  Text(_routeError!, style: const TextStyle(fontSize: 11.5, color: Color(0xFFD64541), fontWeight: FontWeight.w600)),
                ],
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(flex: 3, child: GestureDetector(
                    onTap: _routing ? null : () => _routePoints.isNotEmpty ? _clearRoute() : _showRoute(_sel!),
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFFE3C878), _gold, Color(0xFFA98937)]),
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [BoxShadow(color: _gold.withAlpha(110), blurRadius: 14, offset: const Offset(0, 5))],
                      ),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        if (_routing) ...[
                          const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white)),
                          const SizedBox(width: 8),
                          const Text('Finding route…', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                        ] else if (_routePoints.isNotEmpty) ...[
                          const Icon(Icons.close_rounded, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          const Text('Clear Route', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                        ] else ...[
                          const Icon(Icons.route_rounded, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          const Text('Route', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                        ],
                      ]),
                    ),
                  )),
                  const SizedBox(width: 10),
                  Expanded(flex: 2, child: GestureDetector(
                    onTap: () => _sharePlace(_sel!),
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: muted.withAlpha(28),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: muted.withAlpha(60), width: 0.8),
                      ),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.ios_share_rounded, color: onGlass, size: 17),
                        const SizedBox(width: 7),
                        Text('Share', style: TextStyle(color: onGlass, fontWeight: FontWeight.w700, fontSize: 13.5)),
                      ]),
                    ),
                  )),
                ]),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  // ── Glass helpers ──
  Widget _glass(bool dark, {required Widget child, BorderRadius? radius}) {
    return ClipRRect(
      borderRadius: radius ?? BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: (dark ? const Color(0xFF17130C) : Colors.white).withAlpha(dark ? 165 : 185),
            borderRadius: radius ?? BorderRadius.circular(22),
            border: Border.all(color: (dark ? Colors.white : Colors.black).withAlpha(dark ? 30 : 18), width: 0.8),
            boxShadow: [BoxShadow(color: Colors.black.withAlpha(dark ? 90 : 35), blurRadius: 22, offset: const Offset(0, 8))],
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _fab(bool dark, {required VoidCallback onTap, required Widget child}) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            width: 46, height: 46,
            decoration: BoxDecoration(
              color: (dark ? const Color(0xFF17130C) : Colors.white).withAlpha(dark ? 170 : 195),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: (dark ? Colors.white : Colors.black).withAlpha(dark ? 30 : 16), width: 0.8),
              boxShadow: [BoxShadow(color: Colors.black.withAlpha(dark ? 100 : 40), blurRadius: 14, offset: const Offset(0, 5))],
            ),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }

  // ── Sheets ──
  void _showLayers() {
    final dark = widget.isDark;
    final onGlass = dark ? Colors.white : const Color(0xFF15130E);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(12),
        child: _glass(dark,
          radius: BorderRadius.circular(26),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 38, height: 4,
                decoration: BoxDecoration(color: onGlass.withAlpha(60), borderRadius: BorderRadius.circular(3)))),
              const SizedBox(height: 14),
              Text('Map style', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: onGlass)),
              const SizedBox(height: 14),
              Row(children: List.generate(4, (i) {
                const names = ['Standard', 'Satellite', 'Hybrid', 'Terrain'];
                final active = _style == i;
                return Expanded(child: Padding(
                  padding: EdgeInsets.only(right: i < 3 ? 10 : 0),
                  child: GestureDetector(
                    onTap: () { setState(() => _style = i); Navigator.pop(ctx); },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 76,
                      decoration: BoxDecoration(
                        color: active ? _gold : onGlass.withAlpha(14),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: active ? _gold : onGlass.withAlpha(35), width: active ? 1.6 : 0.7),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(_mapStyleIcon(i), size: 24, color: active ? Colors.white : onGlass),
                        const SizedBox(height: 6),
                        Text(names[i], style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700,
                          color: active ? Colors.white : onGlass)),
                      ]),
                    ),
                  ),
                ));
              })),
            ]),
          ),
        ),
      ),
    );
  }


  void _showFavorites() {
    final dark = widget.isDark;
    final onGlass = dark ? Colors.white : const Color(0xFF15130E);
    final muted = dark ? Colors.white60 : Colors.black54;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(12),
        child: _glass(dark,
          radius: BorderRadius.circular(26),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 38, height: 4,
                decoration: BoxDecoration(color: onGlass.withAlpha(60), borderRadius: BorderRadius.circular(3)))),
              const SizedBox(height: 14),
              Row(children: [
                const Text('⭐', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Text('Saved places', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: onGlass)),
              ]),
              const SizedBox(height: 10),
              if (_favorites.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: Text('Tap ⭐ on any place to save it here.',
                    style: TextStyle(color: muted, fontSize: 13))),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: ListView(shrinkWrap: true, children: _favorites.map((f) => InkWell(
                    onTap: () {
                      Navigator.pop(ctx);
                      if (!_places.any((p) => p['place_id'] == f['place_id'])) {
                        setState(() => _places = [f, ..._places]);
                      }
                      _selectPlace(f);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(children: [
                        Container(
                          width: 38, height: 38,
                          decoration: BoxDecoration(color: _gold.withAlpha(45), borderRadius: BorderRadius.circular(12)),
                          child: Icon(Icons.place_rounded, color: _gold, size: 19),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(f['name'] as String, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: onGlass, fontSize: 13.5, fontWeight: FontWeight.w600))),
                        GestureDetector(
                          onTap: () { _toggleFav(f); Navigator.pop(ctx); _showFavorites(); },
                          child: Icon(Icons.close_rounded, size: 17, color: muted),
                        ),
                      ]),
                    ),
                  )).toList()),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
