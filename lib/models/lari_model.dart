import 'dart:convert';

LariModel lariModelFromJson(String str) => LariModel.fromJson(json.decode(str));
String lariModelToJson(LariModel data) => json.encode(data.toJson());

class LariModel {
  LariModel({
    required this.id,
    required this.mulai,
    this.selesai,
    this.jarak,
    this.durasi,
  });

  int id;
  DateTime mulai;
  DateTime? selesai;
  double? jarak; // dalam meter
  int? durasi; // dalam detik

  factory LariModel.fromJson(Map<String, dynamic> json) => LariModel(
    id: json["id"],
    mulai: DateTime.parse(json["mulai"]),
    selesai: json["selesai"] != null ? DateTime.parse(json["selesai"]) : null,
    jarak: json["jarak"] != null ? (json["jarak"] as num).toDouble() : null,
    durasi: json["durasi"],
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "mulai": mulai.toIso8601String(),
    "selesai": selesai?.toIso8601String(),
    "jarak": jarak,
    "durasi": durasi,
  };

  Duration? get durasiObj => durasi == null ? null : Duration(seconds: durasi!);

  String get durasiFormat {
    if (durasiObj == null) return "-";
    final d = durasiObj!;
    final jam = d.inHours;
    final menit = d.inMinutes % 60;
    final detik = d.inSeconds % 60;

    if (jam > 0) return "$jam jam $menit menit $detik detik";
    if (menit > 0) return "$menit menit $detik detik";
    return "$detik detik";
  }

  String get jarakKm =>
      jarak == null ? "-" : "${(jarak! / 1000).toStringAsFixed(2)} km";
}
