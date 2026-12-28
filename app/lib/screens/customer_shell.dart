import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../models/app_notification.dart';
import '../services/notification_service.dart';
import 'customer/home_screen.dart';
import 'customer/my_jobs_screen.dart';
import 'customer/post_job_screen.dart';
import 'customer/search_screen.dart';
import 'profile_screen.dart';
import 'shared/notifications_screen.dart';

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key, required this.uid, required this.languageCode});
  final String uid;
  final String languageCode;

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    final screens = [
      CustomerHomeScreen(uid: widget.uid, languageCode: code, onTabChange: (i) => setState(() => _index = i)),
      SearchScreen(uid: widget.uid, languageCode: code),
      PostJobScreen(uid: widget.uid, languageCode: code),
      CustomerMyJobsScreen(
        uid: widget.uid,
        languageCode: code,
        onPostJob: () => setState(() => _index = 2),
      ),
      ProfileScreen(uid: widget.uid, role: 'customer', languageCode: code),
    ];

    return Scaffold(
      body: screens[_index],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFD4E8DA))),
          boxShadow: [BoxShadow(color: Color(0x12176B3A), blurRadius: 16, offset: Offset(0, -4))],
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
          BottomNavigationBarItem(icon: const Icon(Icons.home_rounded), label: t(code, 'home')),
          BottomNavigationBarItem(icon: const Icon(Icons.search_rounded), label: t(code, 'search')),
          BottomNavigationBarItem(
            icon: const Icon(Icons.add_circle_outline_rounded),
            activeIcon: const Icon(Icons.add_circle_rounded),
            label: t(code, 'postJob'),
          ),
          BottomNavigationBarItem(icon: const Icon(Icons.list_alt_rounded), label: t(code, 'myJobs')),
          BottomNavigationBarItem(
            icon: StreamBuilder<List<AppNotification>>(
              stream: NotificationService.inboxStream(widget.uid),
              builder: (context, snap) {
                final unread = (snap.data ?? []).where((n) => !n.read).length;
                if (unread == 0) return const Icon(Icons.person_rounded);
                return Badge(label: Text('$unread'), child: const Icon(Icons.person_rounded));
              },
            ),
            label: t(code, 'profile'),
          ),
            ],
          ),
        ),
      ),
    );
  }
}