import 'dart:convert';

class CleaningRecord {
  const CleaningRecord({
    required this.id,
    required this.modeId,
    required this.modeTitle,
    required this.speakerTarget,
    required this.durationSeconds,
    required this.completedAtIso,
  });

  final String id;
  final String modeId;
  final String modeTitle;
  final String speakerTarget;
  final int durationSeconds;
  final String completedAtIso;

  DateTime get completedAt =>
      DateTime.tryParse(completedAtIso) ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'modeId': modeId,
        'modeTitle': modeTitle,
        'speakerTarget': speakerTarget,
        'durationSeconds': durationSeconds,
        'completedAtIso': completedAtIso,
      };

  factory CleaningRecord.fromMap(Map<String, dynamic> map) {
    return CleaningRecord(
      id: (map['id'] ?? '').toString(),
      modeId: (map['modeId'] ?? 'water_eject').toString(),
      modeTitle: (map['modeTitle'] ?? 'Water Eject').toString(),
      speakerTarget: (map['speakerTarget'] ?? 'bottom').toString(),
      durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 30,
      completedAtIso:
          (map['completedAtIso'] ?? DateTime.now().toIso8601String())
              .toString(),
    );
  }

  static String encodeList(List<CleaningRecord> records) {
    return jsonEncode(records.map((r) => r.toMap()).toList());
  }

  static List<CleaningRecord> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(CleaningRecord.fromMap)
          .toList();
    } catch (_) {
      return [];
    }
  }
}
