import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:syncfusion_flutter_maps/maps.dart';
import 'package:running_trackerv2/database/database_instance.dart';

class CreatePage extends StatefulWidget {
  const CreatePage({super.key});

  @override
  State<CreatePage> createState() => _CreatePageState();
}

class _CreatePageState extends State<CreatePage> {
  final db = DatabaseInstance();
  bool isRunning = false;
  StreamSubscription<Position>? positionStream;

  List<MapLatLng> routePoints = [];
  double totalDistance = 0.0;
  int? lariId;

  DateTime? startTime;
  Duration totalDuration = Duration.zero;
  Timer? durationTimer;

  @override
  void dispose() {
    positionStream?.cancel();
    durationTimer?.cancel();
    super.dispose();
  }

  /// Haversine Formula (hitung jarak meter)
  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const R = 6371000; // meter
    final dLat = (lat2 - lat1) * (pi / 180);
    final dLon = (lon2 - lon1) * (pi / 180);

    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * (pi / 180)) *
            cos(lat2 * (pi / 180)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  /// Mulai tracking
  Future<void> _startRunning() async {
    // Minta izin lokasi
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("GPS tidak aktif, aktifkan dulu")),
      );
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }
    }

    // Simpan sesi lari ke DB
    final id = await db.insertLari({
      "mulai": DateTime.now().toIso8601String(),
      "selesai": null,
    });
    lariId = id;

    // Reset data
    routePoints.clear();
    totalDistance = 0.0;
    startTime = DateTime.now();
    totalDuration = Duration.zero;

    // Timer untuk hitung durasi
    durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        totalDuration = DateTime.now().difference(startTime!);
      });
    });

    // Start GPS tracking
    positionStream =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 5, // update setiap 5 meter
          ),
        ).listen((Position position) async {
          final point = MapLatLng(position.latitude, position.longitude);

          if (routePoints.isNotEmpty) {
            final last = routePoints.last;
            totalDistance += _calculateDistance(
              last.latitude,
              last.longitude,
              point.latitude,
              point.longitude,
            );
          }

          routePoints.add(point);

          // simpan ke tabel detail
          await db.insertDetailLari({
            "lari_id": lariId,
            "waktu": DateTime.now().toIso8601String(),
            "latitude": point.latitude,
            "longitude": point.longitude,
          });

          setState(() {});
        });

    setState(() {
      isRunning = true;
    });
  }

  /// Stop tracking
  Future<void> _stopRunning() async {
    positionStream?.cancel();
    durationTimer?.cancel();

    if (lariId != null) {
      await db.updateLari(lariId!, {
        "selesai": DateTime.now().toIso8601String(),
        "jarak": totalDistance,
        "durasi": totalDuration.inSeconds,
      });
    }

    setState(() {
      isRunning = false;
    });

    Navigator.pop(context); // kembali ke HomePage
  }

  /// Hitung pace (menit/km)
  String _calculatePace() {
    if (totalDistance < 1) return "-";
    final km = totalDistance / 1000;
    final pace = totalDuration.inSeconds / 60 / km; // menit per km
    final paceMin = pace.floor();
    final paceSec = ((pace - paceMin) * 60).round();
    return "$paceMin:${paceSec.toString().padLeft(2, '0')} /km";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Mulai Lari")),
      body: Column(
        children: [
          const SizedBox(height: 10),
          Text(
            "Jarak: ${(totalDistance / 1000).toStringAsFixed(2)} km",
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(
            "Durasi: ${_formatDuration(totalDuration)}",
            style: const TextStyle(fontSize: 18),
          ),
          Text(
            "Pace: ${_calculatePace()}",
            style: const TextStyle(fontSize: 18, color: Colors.green),
          ),
          const SizedBox(height: 10),
          Expanded(child: _buildMap()),
          const SizedBox(height: 10),
          _buildActionButton(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  /// Format durasi jadi hh:mm:ss
  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    return "${twoDigits(d.inHours)}:${twoDigits(d.inMinutes.remainder(60))}:${twoDigits(d.inSeconds.remainder(60))}";
  }

  /// Tombol Mulai / Berhenti
  Widget _buildActionButton() {
    return ElevatedButton(
      onPressed: () {
        if (!isRunning) {
          _startRunning();
        } else {
          _stopRunning();
        }
      },
      child: Text(isRunning ? "Berhenti" : "Mulai"),
    );
  }

  /// Map dengan polyline & marker posisi terakhir
  Widget _buildMap() {
    if (routePoints.isEmpty) {
      return const Center(child: Text("Belum ada data lokasi"));
    }
    return SfMaps(
      layers: [
        MapTileLayer(
          urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
          initialFocalLatLng: routePoints.isNotEmpty
              ? routePoints.last
              : const MapLatLng(-6.125799135172955, 106.9239338729664),
          initialZoomLevel: 15,
          // jumlah marker sesuai jumlah titik
          initialMarkersCount: routePoints.length,
          markerBuilder: (BuildContext context, int index) {
            return MapMarker(
              latitude: routePoints[index].latitude,
              longitude: routePoints[index].longitude,
              child: Icon(
                index == routePoints.length - 1
                    ? Icons
                          .my_location // titik terakhir (posisi sekarang)
                    : Icons.location_on, // titik lain (rute)
                color: index == routePoints.length - 1
                    ? Colors.red
                    : Colors.blue,
                size: 28,
              ),
            );
          },
          sublayers: [
            MapPolylineLayer(
              polylines: {
                MapPolyline(points: routePoints, color: Colors.blue, width: 3),
              },
            ),
          ],
        ),
      ],
    );
  }
}
