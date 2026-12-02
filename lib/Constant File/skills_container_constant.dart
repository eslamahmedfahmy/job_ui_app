import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:job_ui_app/data/app_store.dart';

class SkillsContainer extends StatelessWidget {
  const SkillsContainer({required this.skills, super.key});
  final List<Skill> skills;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 110.h,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final skill in skills)
            Category(
              location_image: skill.asset,
              text: skill.name,
              count: "${skill.level} / 10",
            ),
        ],
      ),
    );
  }
}

class Category extends StatelessWidget {
  final String? location_image;
  final String? text;
  final String? count;

  const Category({
    super.key,
    this.text,
    this.location_image,
    this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 20),
      child: Container(
        height: 90.h,
        width: 120.w,
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(12.r)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (location_image != null)
              Image.asset(
                location_image!,
                height: 35.h,
                width: 40.h,
              )
            else
              Icon(Icons.bolt, size: 30.sp, color: const Color(0XFF01469D)),
            SizedBox(height: 10.h),
            Text(
              text!,
              style: TextStyle(
                  fontSize: 14.sp,
                  color: Colors.black,
                  fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 5.h),
            Text(
              count!,
              style: TextStyle(fontSize: 14.sp, color: Colors.grey.shade700),
            )
          ],
        ),
      ),
    );
  }
}
