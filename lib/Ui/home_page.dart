import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:job_ui_app/data/app_store.dart';
import 'package:job_ui_app/String%20Constant%20File/image_string_file.dart';
import 'package:job_ui_app/String%20Constant%20File/text_string_file.dart';
import 'package:page_transition/page_transition.dart';
import 'Tab_screen/tab_select_screen.dart';
import 'swipe_profile_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool showDone = false;

  Future<void> _addTask() async {
    final title = TextEditingController();
    final time = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New task'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                key: const Key('task_title'),
                controller: title,
                decoration:
                    const InputDecoration(labelText: 'What needs doing?')),
            TextField(
                key: const Key('task_time'),
                controller: time,
                decoration:
                    const InputDecoration(labelText: 'When (optional)')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              key: const Key('task_save'),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Add')),
        ],
      ),
    );
    if (ok == true) {
      AppStore.instance.addTask(title.text, time.text);
      setState(() => showDone = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final store = AppStore.instance;
    final tasks = store.tasksWhere(done: showDone);
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 45, horizontal: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ///_________ app bar start ____________
              SizedBox(
                height: 60.h,
                width: MediaQuery.of(context).size.width,
                // color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    children: [
                      Container(
                        height: 55.h,
                        width: 58.w,
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12.r),
                            image: const DecorationImage(
                                image: AssetImage(profile_2),
                                fit: BoxFit.cover)),
                      ),
                      SizedBox(width: 10.w),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            Morning,
                            style: TextStyle(
                                color: Colors.grey,
                                fontSize: 18.sp,
                                fontWeight: FontWeight.w600),
                          ),
                          Row(
                            children: [
                              const Icon(Icons.arrow_forward,
                                  color: Colors.black),
                              SizedBox(width: 5.w),
                              Text(
                                store.userName,
                                key: const Key('home_name'),
                                style: TextStyle(
                                    color: Colors.black,
                                    fontSize: 20.sp,
                                    fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Spacer(),
                      InkWell(
                        key: const Key('notifications'),
                        onTap: () =>
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(!store.notifications
                                    ? 'Notifications are off (Settings)'
                                    : store.pendingCount == 0
                                        ? 'No new applications'
                                        : '${store.pendingCount} new applications to review'))),
                        child: Icon(
                          store.notifications
                              ? Icons.notification_add
                              : Icons.notifications_off_outlined,
                          color: Colors.black,
                          size: 25.sp,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 25.h),

              ///___________ black Container ________
              InkWell(
                onTap: () {
                  Navigator.push(
                      context,
                      PageTransition(
                          type: PageTransitionType.rightToLeft,
                          duration: const Duration(milliseconds: 400),
                          child: const SwipeProfileScreen()));
                },
                child: Container(
                  height: 85.h,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  width: MediaQuery.of(context).size.width,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(25.r),
                  ),
                  child: Row(
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            store.pendingCount == 0
                                ? 'no new applications'
                                : 'you have ${store.pendingCount} new application${store.pendingCount == 1 ? '' : 's'}',
                            key: const Key('applications_banner'),
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 18.sp,
                                fontWeight: FontWeight.w700),
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            check_them_right_now,
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 16.sp,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Icon(
                        Icons.arrow_forward,
                        color: Colors.white,
                        size: 24.sp,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20.h),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 25),
                child: Row(
                  children: [
                    Text(
                      Tasks,
                      style: TextStyle(
                          color: Colors.black,
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w800),
                    ),
                    const Spacer(),
                    InkWell(
                        key: const Key('add_task'),
                        onTap: _addTask,
                        child:
                            Icon(Icons.add, color: Colors.black, size: 25.sp)),
                  ],
                ),
              ),

              ///_________________ select tab _____________________
              SelectTabPage(
                  onChanged: (i) => setState(() => showDone = i == 1)),

              ///______________ slider list_________
              SizedBox(
                height: 500,
                child: tasks.isEmpty
                    ? Center(
                        child: Text(
                            showDone
                                ? 'Nothing completed yet'
                                : 'All done, nothing to do',
                            key: const Key('tasks_empty'),
                            style:
                                TextStyle(color: Colors.grey, fontSize: 16.sp)),
                      )
                    : ListView.builder(
                        itemCount: tasks.length,
                        itemBuilder: (BuildContext ctx, index) {
                          final task = tasks[index];
                          return Dismissible(
                            key: ValueKey('task_${task.id}'),
                            onDismissed: (direction) {
                              if (direction == DismissDirection.startToEnd) {
                                store.deleteTask(task.id);
                              } else {
                                store.setTaskDone(task.id, !task.done);
                              }
                            },
                            background: slideRightBackground(),
                            secondaryBackground: slideLeftBackground(),
                            child: Container(
                              height: 100.h,
                              width: MediaQuery.of(context).size.width,
                              decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(25.r)),
                              child: Card(
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(25.r)),
                                margin: const EdgeInsets.symmetric(
                                    horizontal: 15, vertical: 5),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 20),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Row(
                                              children: [
                                                Icon(Icons.schedule,
                                                    size: 18.sp),
                                                const SizedBox(width: 8),
                                                Text(task.time,
                                                    style: TextStyle(
                                                        color: Colors
                                                            .grey.shade700)),
                                              ],
                                            ),
                                            SizedBox(height: 10.h),
                                            Text(
                                              task.title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                  color: Colors.black,
                                                  fontWeight: FontWeight.w500,
                                                  fontSize: 17.sp,
                                                  decoration: task.done
                                                      ? TextDecoration
                                                          .lineThrough
                                                      : null),
                                            ),
                                          ],
                                        ),
                                      ),
                                      InkWell(
                                        key: Key('toggle_task_${task.id}'),
                                        onTap: () => store.setTaskDone(
                                            task.id, !task.done),
                                        child: Icon(task.done
                                            ? Icons.undo
                                            : Icons.done),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              )
            ],
          ),
        ),
      ),
    );
  }
}

Widget slideLeftBackground() {
  return Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(25.r),
      color: Colors.green,
    ),
    child: const Padding(
      padding: EdgeInsets.all(10),
      child: Align(
        alignment: Alignment.centerRight,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: <Widget>[
            SizedBox(
              width: 20,
            ),
            Icon(
              Icons.done,
              color: Colors.white,
            ),
            SizedBox(
              width: 5,
            ),
            Text(
              "Done",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.left,
            ),
          ],
        ),
      ),
    ),
  );
}

Widget slideRightBackground() {
  return Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(25.r),
      color: Colors.red,
    ),
    child: const Padding(
      padding: EdgeInsets.all(10),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: <Widget>[
            Icon(
              Icons.delete,
              color: Colors.white,
            ),
            Text(
              " Delete",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.right,
            ),
            SizedBox(
              width: 20,
            ),
          ],
        ),
      ),
    ),
  );
}
