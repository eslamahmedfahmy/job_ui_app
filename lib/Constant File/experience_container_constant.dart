import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:job_ui_app/data/app_store.dart';

class ExperienceContainer extends StatelessWidget {
  const ExperienceContainer({required this.jobs, super.key});
  final List<Job> jobs;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final job in jobs) ...[
          Category(
            location_image: job.asset,
            text: job.role,
            sub_text: job.company,
            date: job.dates,
          ),
          SizedBox(height: 10.h),
        ],
        SizedBox(height: 80.h),
      ],
    );
  }
}

class Category extends StatelessWidget {
  final String? location_image;
  final String? text;
  final String? sub_text;
  final String? date;

  const Category({
    super.key,
    this.text,
    this.location_image,
    this.sub_text,
    this.date,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
      ),
      child: Container(
        height: 100.h,
        width: MediaQuery.of(context).size.width,
        padding: const EdgeInsets.all(10.0),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(25.r)),
        child: Row(
          children: [
            Container(
              height: 55.h,
              width: 60.w,
              decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12.r)),
              child: Container(
                margin: const EdgeInsets.all(10.0),
                height: 20.h,
                width: 20.w,
                decoration: BoxDecoration(
                  color: Colors.blue.shade200,
                  borderRadius: BorderRadius.circular(12.r),
                  image: location_image == null
                      ? null
                      : DecorationImage(
                          image: AssetImage(location_image!),
                          fit: BoxFit.cover,
                        ),
                ),
                child: location_image == null
                    ? const Icon(Icons.business, color: Colors.white)
                    : null,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    text!,
                    style: TextStyle(
                        color: Colors.black,
                        fontSize: 18.sp,
                        fontWeight: FontWeight.bold),
                  ),
                  Text(
                    sub_text!,
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 14.sp,
                    ),
                  ),
                ],
              ),
            ),
            Spacer(),
            Text(
              date!,
              style: TextStyle(
                  color: Colors.black,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}
