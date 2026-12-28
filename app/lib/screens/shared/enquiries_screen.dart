import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../widgets/common.dart';

import '../../core/format.dart';
import '../../core/strings.dart';
import '../../models/enquiry.dart';
import '../../services/job_service.dart';
import '../../services/limits_service.dart';

class EnquiriesScreen extends StatefulWidget {
  const EnquiriesScreen({super.key, required this.uid, required this.role, required this.languageCode});
  final String uid;
  final String role; // 'customer' or 'worker'
  final String languageCode;

  @override
  State<EnquiriesScreen> createState() => _EnquiriesScreenState();
}

class _EnquiriesScreenState extends State<EnquiriesScreen> {
  List<Enquiry> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final field = widget.role == 'worker' ? 'workerId' : 'customerId';
      final snap = await FirebaseFirestore.instance
          .collection('enquiries')
          .where(field, isEqualTo: widget.uid)
          .get();
      final items = snap.docs.map((d) => Enquiry.fromMap(d.id, d.data())).toList();
      items.sort((a, b) {
        final ad = a.createdAt;
        final bd = b.createdAt;
        if (ad == null && bd == null) return 0;
        if (ad == null) return 1;
        if (bd == null) return -1;
        return bd.compareTo(ad);
      });
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _reply(Enquiry e) async {
    final code = widget.languageCode;
    final statusCtrl = ValueNotifier<String>(e.status == 'open' ? 'replied' : e.status);
    final replyCtrl = TextEditingController(text: e.reply);
    final phoneCtrl = TextEditingController(text: e.workerPhone);
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t(code, 'replyEnquiry')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ValueListenableBuilder<String>(
                valueListenable: statusCtrl,
                builder: (_, val, __) => DropdownButtonFormField<String>(
                  value: val,
                  items: ['open', 'replied', 'declined']
                      .map((s) => DropdownMenuItem(value: s, child: Text(t(code, s))))
                      .toList(),
                  onChanged: (v) => statusCtrl.value = v ?? 'replied',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: replyCtrl,
                maxLines: 3,
                decoration: InputDecoration(labelText: t(code, 'replyPlaceholder')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(labelText: t(code, 'workerPhone')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t(code, 'cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t(code, 'send'))),
        ],
      ),
    );
    if (result != true) return;
    try {
      await JobService.replyEnquiry(
        enquiryId: e.id,
        status: statusCtrl.value,
        reply: replyCtrl.text.trim(),
        workerPhone: phoneCtrl.text.trim(),
      );
      await _load();
    } catch (err) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.languageCode;
    if (_loading) return Scaffold(body: const Center(child: CircularProgressIndicator()));
    if (_error != null) {
      return Scaffold(appBar: AppBar(title: Text(t(code, 'enquiries'))), body: Center(child: Text(_error!)));
    }

    return Scaffold(
      appBar: AppBar(title: Text(t(code, 'enquiries'))),
      body: _items.isEmpty
          ? Center(child: Text(t(code, 'noEnquiries')))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.builder(
                itemCount: _items.length,
                itemBuilder: (context, i) {
                  final e = _items[i];
                  final isWorker = widget.role == 'worker';
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(isWorker ? '${t(code, 'customer')}' : '${t(code, 'worker')}', style: const TextStyle(fontWeight: FontWeight.bold)),
                              const Spacer(),
                              StatusChip(status: e.status, languageCode: code),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(e.message),
                          if (e.reply.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(t(code, 'reply'), style: const TextStyle(fontWeight: FontWeight.bold)),
                                  Text(e.reply),
                                  if (e.workerPhone.isNotEmpty) Text('${t(code, 'workerPhone')}: ${e.workerPhone}'),
                                ],
                              ),
                            ),
                          ],
                          if (isWorker) ...[
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton(
                                onPressed: () => _reply(e),
                                child: Text(t(code, 'reply')),
                              ),
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(formatDateTime(e.createdAt, code), style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}