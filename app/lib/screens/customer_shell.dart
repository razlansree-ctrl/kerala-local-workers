import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../core/theme.dart';
import 'customer/home_screen.dart';
import 'customer/my_jobs_screen.dart';
import 'customer/post_job_screen.dart';
import 'customer/search_screen.dart';
import 'profile_screen.dart';

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key, required this.uid, required this.languageCode});
  final String uid;
  final String languageCode;

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _index = 0;
  String? _searchProfession;

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    final screens = [
      CustomerHomeScreen(
        uid: widget.uid,
        languageCode: code,
        onTabChange: (i) => setState(() => _index = i),
        onCategorySelected: (id) => setState(() {
          _searchProfession = id;
          _index = 1;
        }),
      ),
      SearchScreen(uid: widget.uid, languageCode: code, initialProfession: _searchProfession),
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
          border: Border(top: BorderSide(color: AppColors.border)),
          boxShadow: [BoxShadow(color: Color(0x141B6668), blurRadius: 16, offset: Offset(0, -4))],
        ),
        child: SafeArea(
          top: false,
          child: BottomNavigationBar(
            currentIndex: _index,
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.transparent,
            elevation: 0,
            onTap: (i) => setState(() {
              if (i == 1) _searchProfession = null;
              _index = i;
            }),
            items: [
              BottomNavigationBarItem(icon: const Icon(Icons.home_rounded), label: t(code, 'home')),
              BottomNavigationBarItem(icon: const Icon(Icons.search_rounded), label: t(code, 'search')),
              BottomNavigationBarItem(
                icon: _PostAction(active: false),
                activeIcon: _PostAction(active: true),
                label: t(code, 'postJob'),
              ),
              BottomNavigationBarItem(icon: const Icon(Icons.list_alt_rounded), label: t(code, 'myJobs')),
              BottomNavigationBarItem(icon: const Icon(Icons.person_rounded), label: t(code, 'profile')),
            ],
          ),
        ),
      ),
    );
  }
}

class _PostAction extends StatelessWidget {
  const _PostAction({required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: active ? AppColors.primaryDark : AppColors.primary,
        shape: BoxShape.circle,
        boxShadow: const [
          BoxShadow(color: Color(0x401B6668), blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: const Icon(Icons.add_rounded, color: Colors.white, size: 26),
    );
  }
}
