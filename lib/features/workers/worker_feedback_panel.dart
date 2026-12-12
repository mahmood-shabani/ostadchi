import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/worker.dart';
import '../../services/worker_feedback_service.dart';
import '../auth/phone_auth_screen.dart';

class WorkerFeedbackPanel extends StatefulWidget {
  const WorkerFeedbackPanel({super.key, required this.worker});
  final Worker worker;

  @override
  State<WorkerFeedbackPanel> createState() => _WorkerFeedbackPanelState();
}

class _WorkerFeedbackPanelState extends State<WorkerFeedbackPanel> {
  final _service = WorkerFeedbackService();
  late Future<List<Map<String, dynamic>>> _reviews;

  @override
  void initState() {
    super.initState();
    _reviews = _service.getWorkerReviews(widget.worker.userId);
  }

  Future<bool> _loginIfNeeded() async {
    if (Supabase.instance.client.auth.currentUser != null) return true;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PhoneAuthScreen()),
    );
    return Supabase.instance.client.auth.currentUser != null;
  }

  Future<void> _rate() async {
    if (!await _loginIfNeeded() || !mounted) return;
    List<Map<String, dynamic>> projects;
    try {
      projects = await _service.getEligibleProjects(widget.worker.userId);
    } catch (_) {
      if (mounted) _message('دریافت درخواست‌ها انجام نشد. دوباره تلاش کنید.');
      return;
    }
    if (!mounted) return;
    if (projects.isEmpty) {
      _message('ثبت امتیاز پس از تکمیل یک درخواست با این استادکار امکان‌پذیر است.');
      return;
    }

    String? projectId = projects.first['id'].toString();
    int rating = 5;
    final comment = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('ثبت امتیاز و نظر'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<String>(
                value: projectId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'درخواست تکمیل‌شده'),
                items: projects.map((p) => DropdownMenuItem<String>(
                  value: p['id'].toString(),
                  child: Text(p['title']?.toString() ?? 'درخواست کاری',
                      overflow: TextOverflow.ellipsis),
                )).toList(),
                onChanged: (v) => update(() => projectId = v),
              ),
              const SizedBox(height: 12),
              const Text('امتیاز شما'),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(5, (i) =>
                IconButton(
                  onPressed: () => update(() => rating = i + 1),
                  icon: Icon(i < rating ? Icons.star : Icons.star_border,
                      color: Colors.amber, size: 30),
                ),
              )),
              TextField(
                controller: comment,
                maxLines: 4,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'نظر شما (اختیاری)',
                  border: OutlineInputBorder(),
                ),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext),
                child: const Text('انصراف')),
            FilledButton(
              onPressed: projectId == null ? null : () async {
                try {
                  await _service.submitReview(
                    workerUserId: widget.worker.userId,
                    projectId: projectId!,
                    rating: rating,
                    comment: comment.text,
                  );
                  if (!mounted) return;
                  Navigator.pop(dialogContext);
                  setState(() => _reviews = _service.getWorkerReviews(widget.worker.userId));
                  _message('امتیاز و نظر شما ثبت شد.');
                } catch (_) {
                  if (mounted) _message('ثبت نظر انجام نشد. درخواست و اتصال اینترنت را بررسی کنید.');
                }
              },
              child: const Text('ثبت'),
            ),
          ],
        ),
      ),
    );
    comment.dispose();
  }

  Future<void> _report() async {
    if (!await _loginIfNeeded() || !mounted) return;
    const reasons = <String, String>{
      'fraud': 'کلاهبرداری یا درخواست وجه غیرمجاز',
      'harassment': 'مزاحمت یا آزار',
      'false_information': 'اطلاعات نادرست',
      'poor_quality': 'کیفیت نامناسب خدمات',
      'inappropriate_behavior': 'رفتار نامناسب',
      'other': 'سایر موارد',
    };
    String reason = 'other';
    final details = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('گزارش استادکار'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              value: reason,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'علت گزارش'),
              items: reasons.entries.map((e) => DropdownMenuItem<String>(
                value: e.key, child: Text(e.value),
              )).toList(),
              onChanged: (v) => update(() => reason = v ?? 'other'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: details,
              maxLines: 4,
              maxLength: 2000,
              decoration: const InputDecoration(
                labelText: 'توضیحات تکمیلی',
                border: OutlineInputBorder(),
              ),
            ),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext),
                child: const Text('انصراف')),
            FilledButton(
              onPressed: () async {
                try {
                  await _service.reportWorker(
                    workerUserId: widget.worker.userId,
                    reason: reason,
                    details: details.text,
                  );
                  if (!mounted) return;
                  Navigator.pop(dialogContext);
                  _message('گزارش شما برای بررسی ارسال شد.');
                } catch (_) {
                  if (mounted) _message('ارسال گزارش انجام نشد. دوباره تلاش کنید.');
                }
              },
              child: const Text('ارسال گزارش'),
            ),
          ],
        ),
      ),
    );
    details.dispose();
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _reviews,
            builder: (context, snapshot) {
              final rows = snapshot.data ?? [];
              final total = rows.length;
              final average = total == 0
                  ? 0.0
                  : rows.fold<double>(0, (sum, row) =>
                      sum + ((row['rating'] as num?)?.toDouble() ?? 0)) / total;
              return Row(children: [
                const Expanded(child: Text('امتیاز و نظر کاربران',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                const Icon(Icons.star, color: Colors.amber, size: 19),
                Text(total == 0 ? 'بدون امتیاز'
                    : average.toStringAsFixed(1) + ' از ۵  (' + total.toString() + ')'),
              ]);
            },
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _reviews,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(8),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) return const Text('دریافت نظرها ممکن نیست.');
              final rows = (snapshot.data ?? []).take(20).toList();
              if (rows.isEmpty) return const Text('هنوز نظری برای این استادکار ثبت نشده است.');
              return Column(children: rows.map((row) {
                final rating = (row['rating'] as num?)?.toInt() ?? 0;
                final comment = row['comment']?.toString() ?? '';
                final date = DateTime.tryParse(row['created_at']?.toString() ?? '');
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(.45),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      ...List.generate(5, (i) => Icon(
                        i < rating ? Icons.star : Icons.star_border,
                        color: Colors.amber, size: 17,
                      )),
                      const Spacer(),
                      if (date != null) Text(
                        date.toLocal().year.toString() + '/' +
                        date.toLocal().month.toString() + '/' +
                        date.toLocal().day.toString(),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ]),
                    if (comment.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(comment),
                    ],
                  ]),
                );
              }).toList());
            },
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _rate,
            icon: const Icon(Icons.rate_review_outlined),
            label: const Text('ثبت امتیاز و نظر'),
          ),
          Align(
            alignment: Alignment.center,
            child: TextButton.icon(
              onPressed: _report,
              icon: const Icon(Icons.flag_outlined),
              label: const Text('گزارش تخلف یا مشکل'),
              style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            ),
          ),
        ]),
      ),
    );
  }
}
