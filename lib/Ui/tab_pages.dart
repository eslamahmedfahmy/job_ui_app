import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:job_ui_app/data/app_store.dart';
import 'package:job_ui_app/Ui/dashboard_screen.dart';

const Color kBlue = Color(0XFF01469D);

String two(int n) => n.toString().padLeft(2, '0');
String formatDate(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';
String formatTime(DateTime d) => '${two(d.hour)}:${two(d.minute)}';

class _Title extends StatelessWidget {
  const _Title(this.text, {this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 55, 20, 15),
        child: Row(
          children: [
            Text(text,
                style: TextStyle(
                    color: Colors.black,
                    fontSize: 24.sp,
                    fontWeight: FontWeight.w800)),
            const Spacer(),
            if (trailing != null) trailing!,
          ],
        ),
      );
}

Color statusColor(CandidateStatus s) => switch (s) {
      CandidateStatus.pending => Colors.orange.shade700,
      CandidateStatus.shortlisted => kBlue,
      CandidateStatus.rejected => Colors.red.shade600,
      CandidateStatus.hired => Colors.green.shade700,
    };

Widget avatar(Candidate c, {double size = 52}) => Container(
      height: size.h,
      width: size.h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14.r),
        image: DecorationImage(image: AssetImage(c.photo), fit: BoxFit.cover),
      ),
    );

// ---------------------------------------------------------------- Candidates

class CandidatesScreen extends StatefulWidget {
  const CandidatesScreen({super.key});
  @override
  State<CandidatesScreen> createState() => _CandidatesScreenState();
}

class _CandidatesScreenState extends State<CandidatesScreen> {
  CandidateStatus? filter;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: AppStore.instance,
        builder: (context, _) {
          final s = AppStore.instance;
          final list = sampleCandidates
              .where((c) => filter == null || s.statusOf(c) == filter)
              .toList();
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              const _Title('Candidates'),
              SizedBox(
                height: 44.h,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  children: [
                    for (final f in <CandidateStatus?>[
                      null,
                      ...CandidateStatus.values
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          key: Key('filter_${f?.name ?? 'all'}'),
                          label: Text(f == null ? 'All' : f.label),
                          selected: filter == f,
                          selectedColor: kBlue,
                          labelStyle: TextStyle(
                              color: filter == f ? Colors.white : Colors.black),
                          onSelected: (_) => setState(() => filter = f),
                        ),
                      ),
                  ],
                ),
              ),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                      child: Text('No candidates here yet',
                          style:
                              TextStyle(fontSize: 16.sp, color: Colors.grey))),
                ),
              for (final c in list)
                InkWell(
                  key: Key('candidate_${c.id}'),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => DashBoardScreen(candidate: c))),
                  child: Card(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22.r)),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          avatar(c),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.name,
                                    style: TextStyle(
                                        fontSize: 17.sp,
                                        fontWeight: FontWeight.w700)),
                                Text('${c.role}, ${c.location}',
                                    style: TextStyle(
                                        fontSize: 13.sp,
                                        color: Colors.grey.shade700)),
                              ],
                            ),
                          ),
                          Text(s.statusOf(c).label,
                              key: Key('status_${c.id}'),
                              style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w700,
                                  color: statusColor(s.statusOf(c)))),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 110),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------- Chat

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: AppStore.instance,
        builder: (context, _) {
          final s = AppStore.instance;
          final withChat = sampleCandidates
              .where((c) => s.messagesWith(c).isNotEmpty)
              .toList();
          final others =
              sampleCandidates.where((c) => s.messagesWith(c).isEmpty).toList();
          Widget tile(Candidate c) {
            final msgs = s.messagesWith(c);
            return ListTile(
              key: Key('chat_${c.id}'),
              leading: avatar(c, size: 46),
              title: Text(c.name,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                  msgs.isEmpty
                      ? 'Say hi to ${c.name.split(' ').first}'
                      : msgs.last.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              trailing: msgs.isEmpty
                  ? null
                  : Text(formatTime(msgs.last.at),
                      style: const TextStyle(color: Colors.grey)),
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ChatThreadScreen(candidate: c))),
            );
          }

          return ListView(
            padding: EdgeInsets.zero,
            children: [
              const _Title('Chat'),
              if (withChat.isNotEmpty) ...withChat.map(tile),
              if (others.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
                  child: Text('Start a conversation',
                      style: TextStyle(
                          fontSize: 14.sp,
                          color: Colors.grey,
                          fontWeight: FontWeight.w600)),
                ),
              ...others.map(tile),
              const SizedBox(height: 110),
            ],
          );
        },
      ),
    );
  }
}

/// Your side of a conversation. Messages are saved on the device. There is no server, so candidates do not reply.
class ChatThreadScreen extends StatefulWidget {
  const ChatThreadScreen({required this.candidate, super.key});
  final Candidate candidate;
  @override
  State<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends State<ChatThreadScreen> {
  final controller = TextEditingController();

  void _send() {
    AppStore.instance.sendMessage(widget.candidate, controller.text);
    controller.clear();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.candidate;
    return Scaffold(
      appBar: AppBar(
          title: Text(c.name), backgroundColor: Colors.white, elevation: 0),
      body: Column(
        children: [
          Expanded(
            child: ListenableBuilder(
              listenable: AppStore.instance,
              builder: (context, _) {
                final msgs = AppStore.instance.messagesWith(c);
                if (msgs.isEmpty) {
                  return Center(
                      child: Text('No messages yet',
                          style:
                              TextStyle(color: Colors.grey, fontSize: 15.sp)));
                }
                return ListView(
                  padding: const EdgeInsets.all(15),
                  children: [
                    for (final m in msgs)
                      Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8, left: 60),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                              color: kBlue,
                              borderRadius: BorderRadius.circular(18.r)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(m.text,
                                  style: const TextStyle(color: Colors.white)),
                              Text(formatTime(m.at),
                                  style: const TextStyle(
                                      color: Colors.white60, fontSize: 10)),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('chat_field'),
                      controller: controller,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Message ${c.name.split(' ').first}',
                        filled: true,
                        fillColor: Colors.grey.shade200,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(30.r),
                            borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                      key: const Key('chat_send'),
                      style: IconButton.styleFrom(backgroundColor: kBlue),
                      onPressed: _send,
                      icon: const Icon(Icons.send)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ Interviews

class InterviewsScreen extends StatelessWidget {
  const InterviewsScreen({super.key});

  Future<void> _schedule(BuildContext context) async {
    final candidate = await showDialog<Candidate>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Interview with'),
        children: [
          for (final c in sampleCandidates)
            SimpleDialogOption(
                key: Key('pick_${c.id}'),
                onPressed: () => Navigator.pop(ctx, c),
                child: Text(c.name)),
        ],
      ),
    );
    if (candidate == null || !context.mounted) return;
    final now = DateTime.now();
    final date = await showDatePicker(
        context: context,
        initialDate: now,
        firstDate: now.subtract(const Duration(days: 1)),
        lastDate: now.add(const Duration(days: 365)));
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
        context: context, initialTime: const TimeOfDay(hour: 10, minute: 0));
    if (time == null) return;
    AppStore.instance.scheduleInterview(candidate,
        DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: AppStore.instance,
        builder: (context, _) {
          final list = AppStore.instance.interviews;
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              _Title(
                'Interviews',
                trailing: IconButton(
                    key: const Key('schedule_interview'),
                    onPressed: () => _schedule(context),
                    icon: Icon(Icons.add, size: 28.sp)),
              ),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                      child: Text('No interviews scheduled. Tap + to add one.',
                          textAlign: TextAlign.center,
                          style:
                              TextStyle(fontSize: 16.sp, color: Colors.grey))),
                ),
              for (final i in list)
                Dismissible(
                  key: ValueKey('interview_${i.id}'),
                  onDismissed: (_) => AppStore.instance.removeInterview(i.id),
                  background: Container(
                      color: Colors.red,
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(left: 20),
                      child: const Icon(Icons.delete, color: Colors.white)),
                  child: ListTile(
                    key: Key('interview_tile_${i.id}'),
                    leading: avatar(candidateById(i.candidateId), size: 46),
                    title: Text(candidateById(i.candidateId).name,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle:
                        Text('${formatDate(i.at)} at ${formatTime(i.at)}'),
                    trailing: IconButton(
                      key: Key('delete_interview_${i.id}'),
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => AppStore.instance.removeInterview(i.id),
                    ),
                  ),
                ),
              const SizedBox(height: 110),
            ],
          );
        },
      ),
    );
  }
}

// -------------------------------------------------------------------- Settings

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _editName(BuildContext context) async {
    final controller = TextEditingController(text: AppStore.instance.userName);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your name'),
        content:
            TextField(key: const Key('name_field'), controller: controller),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
              key: const Key('name_save'),
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: const Text('Save')),
        ],
      ),
    );
    if (result != null) AppStore.instance.setUserName(result);
  }

  Future<void> _reset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset all data?'),
        content: const Text(
            'Tasks, candidate decisions, chats and interviews go back to the starting state.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              key: const Key('reset_confirm'),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Reset')),
        ],
      ),
    );
    if (ok == true) AppStore.instance.reset();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: AppStore.instance,
        builder: (context, _) {
          final s = AppStore.instance;
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              const _Title('Settings'),
              ListTile(
                key: const Key('edit_name'),
                leading: const Icon(Icons.person_outline),
                title: const Text('Name'),
                subtitle: Text(s.userName, key: const Key('setting_name')),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => _editName(context),
              ),
              const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text('I am looking to',
                      style: TextStyle(fontWeight: FontWeight.w700))),
              RadioGroup<int>(
                groupValue: s.jobType,
                onChanged: (v) => s.setJobType(v ?? 0),
                child: const Column(
                  children: [
                    RadioListTile<int>(
                        key: Key('type_job'),
                        value: 0,
                        title: Text('find a job')),
                    RadioListTile<int>(
                        key: Key('type_employee'),
                        value: 1,
                        title: Text('find an employee')),
                  ],
                ),
              ),
              SwitchListTile(
                key: const Key('notifications_switch'),
                secondary: const Icon(Icons.notifications_none),
                title: const Text('Notifications'),
                subtitle: const Text(
                    'Shown in the app only. No push notifications are sent.'),
                value: s.notifications,
                onChanged: s.setNotifications,
              ),
              ListTile(
                key: const Key('reset_data'),
                leading: const Icon(Icons.restart_alt),
                title: const Text('Reset all data'),
                onTap: () => _reset(context),
              ),
              const SizedBox(height: 110),
            ],
          );
        },
      ),
    );
  }
}
