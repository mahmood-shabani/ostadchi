import 'package:supabase_flutter/supabase_flutter.dart';

class WorkerFeedbackService {
  SupabaseClient get _client => Supabase.instance.client;

  Future<List<Map<String, dynamic>>> getWorkerReviews(String workerUserId) async {
    final profile = await _client.from('worker_profiles').select('id')
        .eq('user_id', workerUserId).maybeSingle();
    if (profile == null) return [];
    final rows = await _client.from('reviews')
        .select('rating, comment, created_at')
        .eq('worker_id', profile['id'])
        .eq('is_visible', true)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> getEligibleProjects(String workerUserId) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('برای ثبت امتیاز ابتدا وارد حساب شوید.');
    final projects = await _client.from('projects')
        .select('id, title, created_at')
        .eq('customer_id', user.id)
        .eq('target_worker_id', workerUserId)
        .eq('status', 'completed')
        .order('created_at', ascending: false);
    if (projects.isEmpty) return [];
    final reviews = await _client.from('reviews').select('project_id')
        .eq('customer_id', user.id);
    final reviewedIds = (reviews as List)
        .map((row) => row['project_id'].toString()).toSet();
    return List<Map<String, dynamic>>.from(projects)
        .where((project) => !reviewedIds.contains(project['id'].toString()))
        .toList();
  }

  Future<void> submitReview({
    required String workerUserId,
    required String projectId,
    required int rating,
    required String comment,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('برای ثبت امتیاز ابتدا وارد حساب شوید.');
    final profile = await _client.from('worker_profiles').select('id')
        .eq('user_id', workerUserId).single();
    await _client.from('reviews').insert({
      'project_id': projectId,
      'worker_id': profile['id'],
      'customer_id': user.id,
      'rating': rating,
      'comment': comment.trim(),
    });
  }

  Future<void> reportWorker({
    required String workerUserId,
    required String reason,
    required String details,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('برای ارسال گزارش ابتدا وارد حساب شوید.');
    final profile = await _client.from('worker_profiles').select('id')
        .eq('user_id', workerUserId).single();
    await _client.from('worker_reports').insert({
      'reporter_id': user.id,
      'worker_id': profile['id'],
      'reason': reason,
      'details': details.trim(),
    });
  }
}
