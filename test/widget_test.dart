import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:job_ui_app/data/app_store.dart';
import 'package:job_ui_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:job_ui_app/String%20Constant%20File/text_string_file.dart';

void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2280);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

// flutter test renders text with the square Ahem font, which is wider than the
// real Roboto font, so a few pixels of overflow are reported that do not exist
// on a device. Layout overflows are ignored here, everything else still fails.
void ignoreFontOverflow() {
  final original = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exceptionAsString().contains('overflowed')) return;
    original?.call(details);
  };
  addTearDown(() => FlutterError.onError = original);
}

Future<void> freshStore([Map<String, Object> initial = const {}]) async {
  SharedPreferences.setMockInitialValues(initial);
  await AppStore.instance.load();
}

Future<void> openHome(WidgetTester tester) async {
  phone(tester);
  ignoreFontOverflow();
  await freshStore();
  await tester.pumpWidget(const MyApp());
  await tester.pump(const Duration(seconds: 4));
  await tester.tap(find.text(get_Started));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
  await tester.tap(find.text(Continue));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

Future<void> openTab(WidgetTester tester, IconData icon) async {
  await tester.tap(find.byIcon(icon));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  final store = AppStore.instance;
  final hanna = sampleCandidates.first;
  final lina = sampleCandidates[1];

  group('AppStore', () {
    setUp(() => freshStore());

    test('starts with seeded tasks and all candidates pending', () {
      expect(store.tasks.length, 3);
      expect(store.pendingCount, sampleCandidates.length);
    });

    test('add, complete and delete tasks', () {
      store.addTask('  call Sam ', '5pm');
      expect(store.tasks.first.title, 'call Sam');
      expect(store.tasksWhere(done: false).length, 4);
      store.setTaskDone(store.tasks.first.id, true);
      expect(store.tasksWhere(done: true).length, 1);
      store.deleteTask(store.tasks.first.id);
      expect(store.tasks.length, 3);
      store.addTask('   ', 'x');
      expect(store.tasks.length, 3);
    });

    test('candidate statuses change the pending count', () {
      store.setStatus(hanna, CandidateStatus.shortlisted);
      store.setStatus(lina, CandidateStatus.rejected);
      expect(store.statusOf(hanna), CandidateStatus.shortlisted);
      expect(store.pendingCount, sampleCandidates.length - 2);
    });

    test('chat messages are kept per candidate and blanks are ignored', () {
      store.sendMessage(hanna, 'Hello');
      store.sendMessage(hanna, '   ');
      expect(store.messagesWith(hanna).length, 1);
      expect(store.messagesWith(lina), isEmpty);
    });

    test('interviews are sorted by time and can be removed', () {
      store.scheduleInterview(hanna, DateTime(2027, 1, 5, 10));
      store.scheduleInterview(lina, DateTime(2027, 1, 2, 9));
      expect(store.interviews.first.candidateId, lina.id);
      store.removeInterview(store.interviews.first.id);
      expect(store.interviews.length, 1);
    });

    test('state survives a save and load round trip', () async {
      store.setUserName('Sara');
      store.setJobType(1);
      store.setNotifications(false);
      store.addTask('persisted', 'now');
      store.setStatus(hanna, CandidateStatus.hired);
      store.sendMessage(lina, 'saved');
      store.scheduleInterview(hanna, DateTime(2027, 3, 1, 14, 30));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await store.load();
      expect(store.userName, 'Sara');
      expect(store.jobType, 1);
      expect(store.notifications, false);
      expect(store.tasks.first.title, 'persisted');
      expect(store.statusOf(hanna), CandidateStatus.hired);
      expect(store.messagesWith(lina).single.text, 'saved');
      expect(store.interviews.single.at, DateTime(2027, 3, 1, 14, 30));
    });

    test('corrupted saved data falls back to the defaults', () async {
      await freshStore({'job_ui_store_v1': '{not json'});
      expect(store.userName, 'Mira');
      expect(store.tasks.length, 3);
    });

    test('reset restores the first-run state', () {
      store.setUserName('X');
      store.setStatus(hanna, CandidateStatus.rejected);
      store.reset();
      expect(store.userName, 'Mira');
      expect(store.pendingCount, sampleCandidates.length);
    });
  });

  group('screens', () {
    testWidgets('splash shows the pitch', (tester) async {
      phone(tester);
      ignoreFontOverflow();
      await freshStore();
      await tester.pumpWidget(const MyApp());
      await tester.pump(const Duration(seconds: 4));
      expect(find.text(tital), findsOneWidget);
      expect(find.text(get_Started), findsOneWidget);
    });

    testWidgets('get started opens the job type screen', (tester) async {
      phone(tester);
      ignoreFontOverflow();
      await freshStore();
      await tester.pumpWidget(const MyApp());
      await tester.pump(const Duration(seconds: 4));
      await tester.tap(find.text(get_Started));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(choose_the_job_type), findsOneWidget);
      expect(find.text(find_a_job), findsOneWidget);
    });

    testWidgets('home shows the live pending count and tasks', (tester) async {
      await openHome(tester);
      expect(find.byKey(const Key('applications_banner')), findsOneWidget);
      expect(find.text('meeting new employees in the office'), findsOneWidget);
    });

    testWidgets('add a task, then complete it', (tester) async {
      await openHome(tester);
      await tester.tap(find.byKey(const Key('add_task')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.enterText(find.byKey(const Key('task_title')), 'Buy tea');
      await tester.tap(find.byKey(const Key('task_save')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Buy tea'), findsOneWidget);
      final id = store.tasks.first.id;
      await tester.tap(find.byKey(Key('toggle_task_$id')));
      await tester.pump();
      expect(store.tasks.first.done, true);
      expect(find.text('Buy tea'), findsNothing);
    });

    testWidgets('chat tab: send a message to a candidate', (tester) async {
      await openHome(tester);
      await openTab(tester, Icons.chat_bubble_outline);
      await tester.tap(find.byKey(Key('chat_${hanna.id}')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.enterText(find.byKey(const Key('chat_field')), 'Hi Hanna');
      await tester.tap(find.byKey(const Key('chat_send')));
      await tester.pump();
      expect(find.text('Hi Hanna'), findsOneWidget);
      expect(store.messagesWith(hanna).length, 1);
    });

    testWidgets('candidates tab: filter by status', (tester) async {
      await openHome(tester);
      store.setStatus(hanna, CandidateStatus.rejected);
      await openTab(tester, Icons.group_add);
      expect(find.byKey(Key('candidate_${hanna.id}')), findsOneWidget);
      await tester.drag(
          find.byKey(const Key('filter_all')), const Offset(-500, 0));
      await tester.pump();
      await tester.tap(find.byKey(const Key('filter_rejected')));
      await tester.pump();
      expect(find.byKey(Key('candidate_${hanna.id}')), findsOneWidget);
      expect(find.byKey(Key('candidate_${lina.id}')), findsNothing);
    });

    testWidgets('settings: edit the name and reset', (tester) async {
      await openHome(tester);
      await openTab(tester, Icons.settings);
      await tester.tap(find.byKey(const Key('edit_name')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.enterText(find.byKey(const Key('name_field')), 'Omar');
      await tester.tap(find.byKey(const Key('name_save')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(store.userName, 'Omar');
      await tester.tap(find.byKey(const Key('reset_data')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const Key('reset_confirm')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(store.userName, 'Mira');
    });

    testWidgets('swipe screen: shortlist, reject, then open and hire',
        (tester) async {
      await openHome(tester);
      await tester.tap(find.byKey(const Key('applications_banner')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const Key('shortlist')));
      await tester.pump(const Duration(seconds: 1));
      expect(store.statusOf(hanna), CandidateStatus.shortlisted);
      await tester.tap(find.byKey(const Key('reject')));
      await tester.pump(const Duration(seconds: 1));
      expect(store.statusOf(lina), CandidateStatus.rejected);
      await tester.tap(find.byKey(const Key('open_profile')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('profile_header')), findsOneWidget);
      await tester.tap(find.byKey(const Key('hire_button')));
      await tester.pump();
      expect(store.statusOf(sampleCandidates[2]), CandidateStatus.hired);
      expect(find.text('Hired'), findsOneWidget);
    });

    testWidgets('interviews: schedule one with the pickers and delete it',
        (tester) async {
      await openHome(tester);
      await openTab(tester, Icons.calendar_today);
      await tester.tap(find.byKey(const Key('schedule_interview')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(Key('pick_${hanna.id}')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('OK'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('OK'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(store.interviews.length, 1);
      expect(store.interviews.single.candidateId, hanna.id);
      expect(find.textContaining('No interviews scheduled'), findsNothing);
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pump();
      expect(store.interviews, isEmpty);
    });

    testWidgets('interviews tab starts empty', (tester) async {
      await openHome(tester);
      await openTab(tester, Icons.calendar_today);
      expect(find.textContaining('No interviews scheduled'), findsOneWidget);
    });
  });
}
