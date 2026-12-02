import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:job_ui_app/Constant%20File/experience_container_constant.dart';
import 'package:job_ui_app/Constant%20File/skills_container_constant.dart';
import 'package:job_ui_app/String%20Constant%20File/text_string_file.dart';
import 'package:job_ui_app/Ui/tab_pages.dart';
import 'package:job_ui_app/data/app_store.dart';

class DashBoardScreen extends StatefulWidget {
  const DashBoardScreen({required this.candidate, super.key});

  final Candidate candidate;

  @override
  State<DashBoardScreen> createState() => _DashBoardScreenState();
}

class _DashBoardScreenState extends State<DashBoardScreen> {
  bool get hired =>
      AppStore.instance.statusOf(widget.candidate) == CandidateStatus.hired;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          CustomScrollView(
            physics: BouncingScrollPhysics(),
            scrollDirection: Axis.vertical,
            slivers: [
              SliverToBoxAdapter(
                child: Container(
                  key: const Key('profile_header'),
                  height: 240.h,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius:
                        BorderRadius.vertical(bottom: Radius.circular(25.r)),
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: SafeArea(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                height: 95.h,
                                width: 100.w,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(25.r),
                                  border: Border.all(color: Colors.white70),
                                  image: DecorationImage(
                                    image: AssetImage(widget.candidate.photo),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              SizedBox(height: 8.h),
                              Text(widget.candidate.name,
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 22.sp,
                                      fontWeight: FontWeight.bold)),
                              SizedBox(height: 4.h),
                              Text(widget.candidate.role,
                                  style: TextStyle(
                                      color: Colors.grey,
                                      fontSize: 16.sp,
                                      fontWeight: FontWeight.w500)),
                              SizedBox(height: 4.h),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.location_on_outlined,
                                      color: Colors.grey),
                                  SizedBox(width: 5.w),
                                  Text(widget.candidate.location,
                                      style: TextStyle(
                                          color: Colors.grey, fontSize: 16.sp)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      SafeArea(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              key: const Key('profile_back'),
                              color: Colors.white,
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.arrow_back),
                            ),
                            IconButton(
                              color: Colors.white,
                              onPressed: () {},
                              icon: const Icon(Icons.more_horiz),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              ///______________________
              SliverList(
                delegate: SliverChildListDelegate(
                  [
                    // ignore: avoid_unnecessary_containers
                    Container(
                      // padding: EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: 20, horizontal: 20),
                            child: Text(
                              about_me,
                              style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 20.sp,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              widget.candidate.about,
                              style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w500),
                            ),
                          ),
                          SizedBox(height: 25.h),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              skills,
                              style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 20.sp,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          SizedBox(height: 20.h),

                          ///_____________ Skills container constant _________________
                          SkillsContainer(skills: widget.candidate.skills),

                          ///_________________experience___________
                          SizedBox(height: 25.h),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              experience,
                              style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 20.sp,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),

                          ExperienceContainer(jobs: widget.candidate.jobs),
                          SizedBox(height: 20.h),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          ///_________________ ElevatedButton ___________________
          Padding(
            padding: const EdgeInsets.all(8),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Row(
                children: [
                  SizedBox(
                    height: 65.h,
                    width: 170.w,
                    child: ElevatedButton(
                      key: const Key('chat_button'),
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => ChatThreadScreen(
                                  candidate: widget.candidate))),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0XFF01469D),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(50),
                        ),
                      ),
                      child: Text(
                        chat,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20.sp,
                            fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                  Spacer(),
                  SizedBox(
                    height: 65.h,
                    width: 170.w,
                    child: ElevatedButton(
                      key: const Key('hire_button'),
                      onPressed: hired
                          ? null
                          : () {
                              AppStore.instance.setStatus(
                                  widget.candidate, CandidateStatus.hired);
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(
                                          '${widget.candidate.name} hired')));
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        disabledBackgroundColor: Colors.green.shade700,
                        disabledForegroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(50),
                        ),
                      ),
                      child: Text(
                        hired ? 'Hired' : hire,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 20.sp,
                            fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        ],
      ),
      //*******************************************************
    );
  }
}
