import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../models/job_request.dart';
import 'job_detail_screen.dart';

class CustomerMyJobsScreen extends StatelessWidget {
  const CustomerMyJobsScreen({super.key, required this.uid, required this.languageCode});
  final String uid;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final code = languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(t(code, 'myJobs'))),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('jobRequests')
            .where('customerId', isEqualTo: uid)
            .snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(child: Text(t(code, 'noJobs')));
          }
          final jobs = docs.map((d) => JobRequest.fromMap(d.id, d.data())).toList();
          jobs.sort((a, b) {
            final ad = a.createdAt;
            final bd = b.createdAt;
            if (ad == null && bd == null) return 0;
            if (ad == null) return 1;
            if (bd == null) return -1;
            return bd.compareTo(ad);
          });
          return ListView.builder(
            itemCount: jobs.length,
            itemBuilder: (context, i) {
              final j = jobs[i];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  title: Text(j.description, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${t(code, j.status)} • ${j.areaName}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CustomerJobDetailScreen(jobId: j.id, uid: uid, languageCode: code),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}