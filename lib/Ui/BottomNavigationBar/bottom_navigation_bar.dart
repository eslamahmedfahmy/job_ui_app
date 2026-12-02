import 'package:job_ui_app/Ui/tab_pages.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:job_ui_app/Ui/home_page.dart';

class BottomNavigationScreen extends StatefulWidget {
  const BottomNavigationScreen({super.key});

  @override
  State<BottomNavigationScreen> createState() => _BottomNavigationScreenState();
}

class _BottomNavigationScreenState extends State<BottomNavigationScreen> {
  int current_index = 0;
  final List<Widget> pages = [
    const HomePage(),
    const ChatListScreen(),
    const InterviewsScreen(),
    const CandidatesScreen(),
    const SettingsScreen(),
  ];

  static const _icons = [
    Icons.dashboard_customize,
    Icons.chat_bubble_outline,
    Icons.calendar_today,
    Icons.group_add,
    Icons.settings,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: current_index,
        children: pages,
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 25),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(25.r),
            ),
            padding: const EdgeInsets.all(8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                for (var i = 0; i < _icons.length; i++)
                  GestureDetector(
                    key: Key('nav_$i'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => current_index = i),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: i == current_index
                            ? const Color(0XFF01469D)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Icon(_icons[i],
                          size: 25.sp,
                          color: i == current_index
                              ? Colors.white
                              : Colors.grey.shade500),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
