import 'package:flutter/material.dart';

import '../core/strings.dart';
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
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        type: BottomNavigationBarType.fixed,
        onTap: (i) => setState(() => _index = i),
        items: [
          BottomNavigationBarItem(icon: const Icon(Icons.dashboard), label: t(code, 'dashboard')),
          BottomNavigationBarItem(icon: const Icon(Icons.work), label: t(code, 'jobFeed')),
          BottomNavigationBarItem(icon: const Icon(Icons.list_alt), label: t(code, 'myJobs')),
          BottomNavigationBarItem(icon: const Icon(Icons.person), label: t(code, 'profile')),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => EnquiriesScreen(uid: widget.uid, role: 'worker', languageCode: code)),
        ),
        child: const Icon(Icons.message),
      ),
    );
  }
}