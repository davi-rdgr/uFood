import 'package:ufood_admin/core/di/app_dependencies.dart';
import 'package:ufood_admin/features/report/view/report_view.dart';
import 'package:flutter/material.dart';

class ReportRoute extends StatelessWidget {
  const ReportRoute({super.key});

  @override
  Widget build(BuildContext context) =>
      ReportView(controller: deps.reportFullDependencies.report);
}
