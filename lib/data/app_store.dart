import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:job_ui_app/String%20Constant%20File/image_string_file.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum CandidateStatus { pending, shortlisted, rejected, hired }

extension CandidateStatusLabel on CandidateStatus {
  String get label => switch (this) {
        CandidateStatus.pending => 'Pending',
        CandidateStatus.shortlisted => 'Shortlisted',
        CandidateStatus.rejected => 'Rejected',
        CandidateStatus.hired => 'Hired',
      };
}

class Skill {
  const Skill(this.name, this.level, {this.asset});
  final String name;
  final int level; // out of 10
  final String? asset;
}

class Job {
  const Job(this.role, this.company, this.dates, {this.asset});
  final String role;
  final String company;
  final String dates;
  final String? asset;
}

class Candidate {
  const Candidate({
    required this.id,
    required this.name,
    required this.role,
    required this.location,
    required this.photo,
    required this.about,
    required this.skills,
    required this.jobs,
  });
  final String id;
  final String name;
  final String role;
  final String location;
  final String photo;
  final String about;
  final List<Skill> skills;
  final List<Job> jobs;
}

/// Fictional sample candidates. The photos are the stock photos bundled with the app.
const List<Candidate> sampleCandidates = [
  Candidate(
    id: 'hanna',
    name: 'Hanna Dias',
    role: 'ux/ui designer',
    location: 'berlin, germany',
    photo: home_Profile_img_5,
    about:
        'i have been working as a ui/ux designer for more than 3 years. i am engaged in the design of mobile apps and design systems.',
    skills: [
      Skill('Figma', 10, asset: skill_1),
      Skill('after effects', 7, asset: skill_3),
      Skill('illustrator', 7, asset: skill_2),
    ],
    jobs: [
      Job('lead ux/ui', 'google inc', '02/2021 - now', asset: google_1),
      Job('senior ux/ui', 'snap inc', '07/2020 - 01/2021', asset: snap_1),
      Job('middle ux/ui', 'meta', '08/2018 - 05/2021', asset: mete_1),
      Job('junior ux/ui', 'pocket lnc', '03/2017 - 07/2018', asset: pocket),
    ],
  ),
  Candidate(
    id: 'lina',
    name: 'Lina Vogel',
    role: 'product designer',
    location: 'munich, germany',
    photo: Profile_img_1,
    about:
        'product designer focused on onboarding flows and research. i like turning messy ideas into simple screens.',
    skills: [
      Skill('Sketch', 9),
      Skill('prototyping', 8),
      Skill('user research', 7)
    ],
    jobs: [
      Job('product designer', 'northwind', '01/2022 - now'),
      Job('ui designer', 'bluepeak', '06/2019 - 12/2021'),
    ],
  ),
  Candidate(
    id: 'marco',
    name: 'Marco Bianchi',
    role: 'flutter developer',
    location: 'milan, italy',
    photo: Profile_img_2,
    about:
        'mobile developer shipping flutter apps for four years, with a bias for clean state management and tests.',
    skills: [Skill('Flutter', 9), Skill('Dart', 9), Skill('Firebase', 7)],
    jobs: [
      Job('flutter developer', 'appforge', '03/2022 - now'),
      Job('android developer', 'mobilio', '09/2018 - 02/2022'),
    ],
  ),
  Candidate(
    id: 'daniel',
    name: 'Daniel Okafor',
    role: 'backend developer',
    location: 'london, uk',
    photo: Profile_img_3,
    about:
        'backend engineer building reliable apis. comfortable with databases, queues and on-call.',
    skills: [Skill('Node.js', 9), Skill('PostgreSQL', 8), Skill('Docker', 7)],
    jobs: [
      Job('backend developer', 'cloudly', '05/2021 - now'),
      Job('software engineer', 'paylane', '08/2017 - 04/2021'),
    ],
  ),
  Candidate(
    id: 'jonas',
    name: 'Jonas Weber',
    role: 'data analyst',
    location: 'vienna, austria',
    photo: Profile_img_4,
    about:
        'data analyst who likes dashboards that people actually open. sql first, python when needed.',
    skills: [Skill('SQL', 9), Skill('Python', 7), Skill('Power BI', 8)],
    jobs: [
      Job('data analyst', 'retailix', '10/2020 - now'),
      Job('junior analyst', 'numbers gmbh', '07/2018 - 09/2020'),
    ],
  ),
];

Candidate candidateById(String id) =>
    sampleCandidates.firstWhere((c) => c.id == id);

class TaskItem {
  TaskItem(this.id, this.title, this.time, {this.done = false});
  final int id;
  final String title;
  final String time;
  bool done;

  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, 'time': time, 'done': done};
  factory TaskItem.fromJson(Map<String, dynamic> j) =>
      TaskItem(j['id'] as int, j['title'] as String, j['time'] as String,
          done: j['done'] as bool);
}

class ChatMessage {
  const ChatMessage(this.text, this.at);
  final String text;
  final DateTime at;
}

class Interview {
  const Interview(this.id, this.candidateId, this.at);
  final int id;
  final String candidateId;
  final DateTime at;
}

/// Local app state, saved on the device with shared_preferences. There is no backend.
class AppStore extends ChangeNotifier {
  AppStore._();
  static final AppStore instance = AppStore._();
  static const _key = 'job_ui_store_v1';

  String userName = 'Mira';
  int jobType = 0; // 0 = find a job, 1 = find an employee
  bool notifications = true;
  final List<TaskItem> tasks = [];
  final Map<String, CandidateStatus> _status = {};
  final Map<String, List<ChatMessage>> chats = {};
  final List<Interview> interviews = [];
  // Past the seeded task ids, so the first task a user adds cannot reuse one.
  int _nextId = _defaultTasks().length + 1;

  static List<TaskItem> _defaultTasks() => [
        TaskItem(1, 'meeting new employees in the office', 'today / 2pm - 4pm'),
        TaskItem(2, 'review the designer applications', 'today / 4pm - 5pm'),
        TaskItem(3, 'send the offer letter', 'tomorrow / 10am - 11am'),
      ];

  CandidateStatus statusOf(Candidate c) =>
      _status[c.id] ?? CandidateStatus.pending;
  List<Candidate> candidatesWith(CandidateStatus s) =>
      sampleCandidates.where((c) => statusOf(c) == s).toList();
  int get pendingCount => candidatesWith(CandidateStatus.pending).length;

  void setStatus(Candidate c, CandidateStatus s) {
    _status[c.id] = s;
    _changed();
  }

  List<TaskItem> tasksWhere({required bool done}) =>
      tasks.where((t) => t.done == done).toList();

  void addTask(String title, String time) {
    final t = title.trim();
    if (t.isEmpty) return;
    tasks.insert(
        0,
        TaskItem(
            _nextId++, t, time.trim().isEmpty ? 'no time set' : time.trim()));
    _changed();
  }

  void setTaskDone(int id, bool done) {
    for (final t in tasks) {
      if (t.id == id) t.done = done;
    }
    _changed();
  }

  void deleteTask(int id) {
    tasks.removeWhere((t) => t.id == id);
    _changed();
  }

  void setUserName(String v) {
    if (v.trim().isEmpty) return;
    userName = v.trim();
    _changed();
  }

  void setJobType(int v) {
    jobType = v;
    _changed();
  }

  void setNotifications(bool v) {
    notifications = v;
    _changed();
  }

  List<ChatMessage> messagesWith(Candidate c) => chats[c.id] ?? const [];

  void sendMessage(Candidate c, String text, {DateTime? now}) {
    final t = text.trim();
    if (t.isEmpty) return;
    chats
        .putIfAbsent(c.id, () => [])
        .add(ChatMessage(t, now ?? DateTime.now()));
    _changed();
  }

  void scheduleInterview(Candidate c, DateTime at) {
    interviews.add(Interview(_nextId++, c.id, at));
    interviews.sort((a, b) => a.at.compareTo(b.at));
    _changed();
  }

  void removeInterview(int id) {
    interviews.removeWhere((i) => i.id == id);
    _changed();
  }

  /// Back to the first-run state.
  void reset() {
    userName = 'Mira';
    jobType = 0;
    notifications = true;
    tasks
      ..clear()
      ..addAll(_defaultTasks());
    _status.clear();
    chats.clear();
    interviews.clear();
    _nextId = _defaultTasks().length + 1;
    _changed();
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'name': userName,
        'jobType': jobType,
        'notifications': notifications,
        'tasks': tasks.map((t) => t.toJson()).toList(),
        'status': _status.map((k, v) => MapEntry(k, v.name)),
        'chats': chats.map((k, v) => MapEntry(
            k,
            v
                .map((m) => {'t': m.text, 'at': m.at.toIso8601String()})
                .toList())),
        'interviews': interviews
            .map((i) =>
                {'id': i.id, 'c': i.candidateId, 'at': i.at.toIso8601String()})
            .toList(),
        'nextId': _nextId,
      }),
    );
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    userName = 'Mira';
    jobType = 0;
    notifications = true;
    tasks
      ..clear()
      ..addAll(_defaultTasks());
    _status.clear();
    chats.clear();
    interviews.clear();
    _nextId = _defaultTasks().length + 1;
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        userName = j['name'] as String;
        jobType = j['jobType'] as int;
        notifications = j['notifications'] as bool;
        tasks
          ..clear()
          ..addAll((j['tasks'] as List).map(
              (e) => TaskItem.fromJson(Map<String, dynamic>.from(e as Map))));
        (j['status'] as Map).forEach((k, v) {
          _status[k as String] = CandidateStatus.values.byName(v as String);
        });
        (j['chats'] as Map).forEach((k, v) {
          chats[k as String] = (v as List)
              .map((m) => ChatMessage(
                  (m as Map)['t'] as String, DateTime.parse(m['at'] as String)))
              .toList();
        });
        interviews.addAll((j['interviews'] as List).map((e) {
          final m = e as Map;
          return Interview(m['id'] as int, m['c'] as String,
              DateTime.parse(m['at'] as String));
        }));
        interviews.sort((a, b) => a.at.compareTo(b.at));
        _nextId = j['nextId'] as int;
      } catch (_) {
        // A corrupted save is ignored and the app starts fresh.
        userName = 'Mira';
        jobType = 0;
        notifications = true;
        tasks
          ..clear()
          ..addAll(_defaultTasks());
        _status.clear();
        chats.clear();
        interviews.clear();
        _nextId = _defaultTasks().length + 1;
      }
    }
    notifyListeners();
  }
}
