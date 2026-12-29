import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:job_ui_app/data/app_store.dart';

/// The skill in `skill/` is the source of truth for the five sample people.
/// This test fails if the app's const data and `skill/data/candidates` drift,
/// so the demo and the tool cannot quietly disagree.
void main() {
  test('sample candidates match the skill candidate files', () {
    final directory = Directory('skill/data/candidates');
    expect(
      directory.existsSync(),
      isTrue,
      reason: 'missing ${directory.path}; run flutter test from the package root',
    );

    for (final candidate in sampleCandidates) {
      final file = File('${directory.path}/${candidate.id}.json');
      expect(file.existsSync(), isTrue, reason: 'no file for ${candidate.id}');
      final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;

      expect(data['id'], candidate.id);
      expect(data['name'], candidate.name);
      expect(data['role'], candidate.role);
      expect(data['location'], candidate.location);
      expect(data['about'], candidate.about);

      final skills =
          (data['skills'] as List<dynamic>).cast<Map<String, dynamic>>();
      expect(skills.length, candidate.skills.length, reason: candidate.id);
      for (var i = 0; i < skills.length; i++) {
        expect(skills[i]['name'], candidate.skills[i].name,
            reason: '${candidate.id} skill $i');
        expect(skills[i]['level'], candidate.skills[i].level,
            reason: '${candidate.id} skill $i');
      }

      final jobs =
          (data['experience'] as List<dynamic>).cast<Map<String, dynamic>>();
      expect(jobs.length, candidate.jobs.length, reason: candidate.id);
      for (var i = 0; i < jobs.length; i++) {
        expect(jobs[i]['role'], candidate.jobs[i].role,
            reason: '${candidate.id} job $i');
        expect(jobs[i]['company'], candidate.jobs[i].company,
            reason: '${candidate.id} job $i');
        expect(
          _dates(jobs[i]['start'] as String?, jobs[i]['end'] as String?),
          candidate.jobs[i].dates,
          reason: '${candidate.id} job $i',
        );
      }
    }

    final files = directory
        .listSync()
        .whereType<File>()
        .where((file) => file.path.endsWith('.json'));
    expect(files.length, sampleCandidates.length,
        reason: 'the skill has a candidate the app does not show');
  });
}

/// "2021-02" as the app writes it, "02/2021".
String _month(String value) {
  final parts = value.split('-');
  return '${parts[1]}/${parts[0]}';
}

/// The skill's start/end pair as the app's single dates string.
String _dates(String? start, String? end) {
  if (start == null) {
    return '?';
  }
  return '${_month(start)} - ${end == null ? 'now' : _month(end)}';
}
