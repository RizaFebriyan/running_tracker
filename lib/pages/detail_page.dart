import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_maps/maps.dart';
import 'package:running_trackerv2/database/database_instance.dart';
import 'package:running_trackerv2/models/lari_model.dart';

class DetailPage extends StatefulWidget {
  final int lariId;
  const DetailPage({super.key, required this.lariId});

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  final DatabaseInstance _databaseInstance = DatabaseInstance();
  List<MapLatLng> _route = [];
  LariModel? _lari;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final detail = await _databaseInstance.getDetailLari(widget.lariId);
    final allLari = await _databaseInstance.getAllLari();
    final lari = allLari.firstWhere((e) => e.id == widget.lariId);

    setState(() {
      _route = detail;
      _lari = lari;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Detail Lari")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: SfMaps(
                layers: [
                  MapTileLayer(
                    urlTemplate:
                        "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                    initialZoomLevel: 15,
                    initialFocalLatLng: _route.isNotEmpty
                        ? _route.first
                        : const MapLatLng(
                            -6.125799135172955,
                            106.9239338729664,
                          ),
                    initialMarkersCount: _route.isNotEmpty ? 2 : 0,
                    markerBuilder: (BuildContext context, int index) {
                      if (index == 0) {
                        // Titik awal
                        return MapMarker(
                          latitude: _route.first.latitude,
                          longitude: _route.first.longitude,
                          child: const Icon(
                            Icons.flag,
                            color: Colors.green,
                            size: 30,
                          ),
                        );
                      } else {
                        // Titik akhir
                        return MapMarker(
                          latitude: _route.last.latitude,
                          longitude: _route.last.longitude,
                          child: const Icon(
                            Icons.stop,
                            color: Colors.red,
                            size: 30,
                          ),
                        );
                      }
                    },
                    sublayers: [
                      MapPolylineLayer(
                        polylines: {
                          MapPolyline(
                            points: _route,
                            color: Colors.red,
                            width: 3,
                          ),
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Waktu Mulai:"),
                Text(_lari!.mulai.toLocal().toString().substring(11, 16)),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Waktu Selesai:"),
                Text(
                  _lari!.selesai?.toLocal().toString().substring(11, 16) ?? "-",
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [const Text("Durasi:"), Text(_lari!.durasiFormat)],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [const Text("Titik:"), Text("${_route.length}")],
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                minimumSize: const Size.fromHeight(50),
              ),
              onPressed: () => Navigator.pop(context),
              child:  const Text("Kembali", style: TextStyle(color: Colors.white),),
            ),
          ],
        ),
      ),
    );
  }
}
