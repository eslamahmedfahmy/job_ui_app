import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:job_ui_app/data/app_store.dart';
import 'package:page_transition/page_transition.dart';
import 'dashboard_screen.dart';

/// Reviews pending applications one at a time. Swipe right or tap the check to shortlist,
/// swipe left or tap the cross to reject. Tap the name area to open the full profile.
class SwipeProfileScreen extends StatelessWidget {
  const SwipeProfileScreen({super.key});

  void _decide(Candidate c, CandidateStatus s) =>
      AppStore.instance.setStatus(c, s);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppStore.instance,
      builder: (context, _) {
        final pending =
            AppStore.instance.candidatesWith(CandidateStatus.pending);
        if (pending.isEmpty) {
          return Scaffold(
            backgroundColor: const Color(0XFF121314),
            appBar: AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                iconTheme: const IconThemeData(color: Colors.white)),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_outline,
                      color: Colors.white, size: 60.sp),
                  SizedBox(height: 15.h),
                  Text('No more applications',
                      key: const Key('no_pending'),
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 22.sp,
                          fontWeight: FontWeight.w700)),
                  SizedBox(height: 6.h),
                  Text('Everyone has been reviewed.',
                      style: TextStyle(color: Colors.white60, fontSize: 15.sp)),
                ],
              ),
            ),
          );
        }
        final c = pending.first;
        return Scaffold(
          body: GestureDetector(
            key: const Key('swipe_area'),
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (v > 300) _decide(c, CandidateStatus.shortlisted);
              if (v < -300) _decide(c, CandidateStatus.rejected);
            },
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                      image: DecorationImage(
                          image: AssetImage(c.photo), fit: BoxFit.cover)),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.8),
                          Colors.black.withValues(alpha: 0.1)
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 55,
                  left: 20,
                  child: InkWell(
                    onTap: () => Navigator.pop(context),
                    child: Icon(Icons.arrow_back,
                        color: Colors.white, size: 25.sp),
                  ),
                ),
                Positioned(
                  top: 55,
                  right: 20,
                  child: Text('${pending.length} left',
                      key: const Key('pending_left'),
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w600)),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        key: const Key('open_profile'),
                        onTap: () => Navigator.push(
                          context,
                          PageTransition(
                              type: PageTransitionType.bottomToTop,
                              duration: const Duration(milliseconds: 400),
                              child: DashBoardScreen(candidate: c)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: SizedBox(
                            width: double.infinity,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.name,
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 28.sp,
                                        fontWeight: FontWeight.bold)),
                                SizedBox(height: 10.h),
                                Text(c.role,
                                    style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 18.sp,
                                        fontWeight: FontWeight.w500)),
                                SizedBox(height: 8.h),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on_outlined,
                                        color: Colors.grey),
                                    SizedBox(width: 5.w),
                                    Text(c.location,
                                        style: TextStyle(
                                            color: Colors.grey,
                                            fontSize: 18.sp,
                                            fontWeight: FontWeight.w500)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(40, 20, 40, 30),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            FloatingActionButton(
                              key: const Key('reject'),
                              heroTag: 'reject',
                              backgroundColor: Colors.white,
                              onPressed: () =>
                                  _decide(c, CandidateStatus.rejected),
                              child: const Icon(Icons.close, color: Colors.red),
                            ),
                            Icon(Icons.keyboard_double_arrow_down,
                                color: Colors.white, size: 35.sp),
                            FloatingActionButton(
                              key: const Key('shortlist'),
                              heroTag: 'shortlist',
                              backgroundColor: const Color(0XFF01469D),
                              onPressed: () =>
                                  _decide(c, CandidateStatus.shortlisted),
                              child:
                                  const Icon(Icons.check, color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
