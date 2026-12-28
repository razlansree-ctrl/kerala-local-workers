import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../core/theme.dart';
import 'profile_screen.dart';
import 'shared/enquiries_screen.dart';
import 'shared/notifications_screen.dart';
import 'worker/dashboard_screen.dart';
import 'worker/job_feed_screen.dart';
import 'worker/worker_my_jobs_screen.dart';

class WorkerShell extends StatefulWidget {
  const WorkerShell({super.key, required this.uid, required this.languageCode});
  final String uid;
  final String languageCode;

  @override
  State<WorkerShell> createState() => _WorkerShellState();
}

class _WorkerShellState extends State<WorkerShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    final screens = [
      WorkerDashboardScreen(uid: widget.uid, languageCode: code),
      WorkerJobFeedScreen(uid: widget.uid, languageCode: code),
      WorkerMyJobsScreen(uid: widget.uid, languageCode: code),
      ProfileScreen(uid: widget.uid, role: 'worker', languageCode: code),
    ];

    return Scaffold(
      body: screens[_index],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
          boxShadow: const [BoxShadow(color: Color(0x141B6668), blurRadius: 16, offset: Offset(0, -4))],
        ),
        child: SafeArea(
          top: false,
          child: BottomNavigationBar(
            currentIndex: _index,
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.transparent,
            elevation: 0,
            onTap: (i) => setState(() => _index = i),
            items: [
          BottomNavigationBarItem(icon: const Icon(Icons.dashboard), label: t(code, 'dashboard')),
          BottomNavigationBarItem(icon: const Icon(Icons.work), label: t(code, 'jobFeed')),
          BottomNavigationBarItem(icon: const Icon(Icons.list_alt), label: t(code, 'myJobs')),
          BottomNavigationBarItem(icon: const Icon(Icons.person), label: t(code, 'profile')),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => EnquiriesScreen(uid: widget.uid, role: 'worker', languageCode: code)),
        ),
        child: const Icon(Icons.message_rounded),
      ),
    );
  }
}