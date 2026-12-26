import 'package:flutter_test/flutter_test.dart';
import 'package:job_ui_app/data/app_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('a task added first does not reuse a seeded id', () async {
    SharedPreferences.setMockInitialValues({});
    final store = AppStore.instance;
    store.reset();
    final seeded = store.tasks.map((task) => task.id).toSet();

    store.addTask('Call the candidate', '');

    final added = store.tasks.first;
    expect(added.title, 'Call the candidate');
    expect(seeded.contains(added.id), isFalse);
  });
}
