import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_hearing_app/logic/participants/participant_profile.dart';

/// Device-local participant profiles dedicated to the SPL – HL research workflow.
/// Kept completely separate from regular assessment participants.
class SplParticipantRepository {
  SplParticipantRepository(this.preferences);

  static const storageKey = 'spl_hl_participants_v1';
  final SharedPreferences preferences;

  Future<List<ParticipantProfile>> load() async {
    final stored = preferences.getString(storageKey);
    if (stored == null) return [];
    final decoded = jsonDecode(stored);
    if (decoded is! List) {
      throw const FormatException('Invalid saved SPL – HL participant list.');
    }
    return decoded.map((entry) {
      if (entry is! Map) {
        throw const FormatException('Invalid saved SPL – HL participant.');
      }
      return ParticipantProfile.fromJson(Map<String, dynamic>.from(entry));
    }).toList();
  }

  Future<void> save(ParticipantProfile participant) async {
    // Read first: never overwrite a malformed/unsupported existing list.
    final profiles = await load();
    final previous = profiles
        .where((item) => item.id == participant.id)
        .firstOrNull;
    final now = DateTime.now().toUtc();
    participant = ParticipantProfile(
      id: participant.id,
      name: participant.name,
      gender: participant.gender,
      age: participant.age,
      createdAt: previous == null
          ? participant.createdAt ?? now
          : previous.createdAt,
      updatedAt: now,
    );
    profiles.removeWhere((item) => item.id == participant.id);
    profiles.insert(0, participant);
    final saved = await preferences.setString(
      storageKey,
      jsonEncode(profiles.map((item) => item.toJson()).toList()),
    );
    if (!saved) {
      throw StateError('SPL – HL participant details could not be saved.');
    }
  }

  Future<void> delete(String id) async {
    // Read first: never overwrite a malformed/unsupported existing list.
    final profiles = await load();
    final before = profiles.length;
    profiles.removeWhere((item) => item.id == id);
    if (profiles.length == before) return;
    final saved = await preferences.setString(
      storageKey,
      jsonEncode(profiles.map((item) => item.toJson()).toList()),
    );
    if (!saved) {
      throw StateError('SPL – HL participant could not be deleted.');
    }
  }
}
