import 'package:flutter/material.dart';

import '../core/strings.dart';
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

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    final screens = [
      Center(child: Text(t(code, 'welcomeCustomer'))),
      Center(child: Text(t(code, 'search'))),
      Center(child: Text(t(code, 'postJob'))),
      Center(child: Text(t(code, 'myJobs'))),
      ProfileScreen(uid: widget.uid, role: 'customer', languageCode: code),
    ];

    return Scaffold(
      body: screens[_index],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        type: BottomNavigationBarType.fixed,
        onTap: (i) => setState(() => _index = i),
        items: [
          BottomNavigationBarItem(icon: const Icon(Icons.home), label: t(code, 'home')),
          BottomNavigationBarItem(icon: const Icon(Icons.search), label: t(code, 'search')),
          BottomNavigationBarItem(icon: const Icon(Icons.add_task), label: t(code, 'postJob')),
          BottomNavigationBarItem(icon: const Icon(Icons.list_alt), label: t(code, 'myJobs')),
          BottomNavigationBarItem(icon: const Icon(Icons.person), label: t(code, 'profile')),
        ],
      ),
    );
  }
}
