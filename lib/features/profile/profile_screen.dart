import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_config.dart';
import '../auth/phone_auth_screen.dart';
import '../../widgets/iran_location_picker.dart';
import '../../services/media_storage_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  final _workerHeadlineController = TextEditingController();
  final _workerBioController = TextEditingController();
  final _yearsController = TextEditingController(text: '0');

  bool _loading = false;
  bool _saving = false;
  bool _hasProfile = false;
  bool _hasWorkerProfile = false;
  String? _avatarUrl;
  List<Map<String, String>> _portfolioImages = [];
  final ImagePicker _imagePicker = ImagePicker();
  final MediaStorageService _mediaStorage = MediaStorageService();
  String? _categoryId;
  String? _selectedCityId;
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _cities = [];

  SupabaseClient get _client => Supabase.instance.client;
  bool get _signedIn =>
      AppConfig.isSupabaseConfigured && _client.auth.currentUser != null;

  @override
  void initState() {
    super.initState();
    if (_signedIn) _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _workerHeadlineController.dispose();
    _workerBioController.dispose();
    _yearsController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    if (!_signedIn) return;
    setState(() => _loading = true);
    try {
      final userId = _client.auth.currentUser!.id;
      final categoryRows = List<Map<String, dynamic>>.from(
        await _client.from('categories').select('id, name, parent_id').eq('is_active', true).order('name'),
      );
      final categoryNamesById = {
        for (final item in categoryRows) item['id'].toString(): item['name'].toString(),
      };
      _categories = categoryRows.map((item) {
        final parentName = categoryNamesById[item['parent_id']?.toString()];
        return {
          ...item,
          'display_name': parentName == null
              ? item['name'].toString()
              : parentName + ' — ' + item['name'].toString(),
        };
      }).toList();
      _cities = [];
      final profile = await _client
          .from('profiles')
          .select('display_name, selected_city_id, avatar_url')
          .eq('id', userId)
          .maybeSingle();
      if (profile != null) {
        _nameController.text = (profile['display_name'] ?? '').toString();
        _avatarUrl = profile['avatar_url']?.toString();
        final cityId = profile['selected_city_id']?.toString();
        if (cityId != null) {
          final city = await _client.from('cities')
              .select('id,name,province,province_id')
              .eq('id', cityId).maybeSingle();
          if (city != null) {
            _selectedCityId = cityId;
            _cities = [Map<String, dynamic>.from(city)];
          }
        }
        _hasProfile = _nameController.text.trim().isNotEmpty &&
            _selectedCityId != null;
      }
      final worker = await _client
          .from('worker_profiles')
          .select('profession, bio, experience_years, category_id')
          .eq('user_id', userId)
          .maybeSingle();
      if (worker != null) {
        _hasWorkerProfile = true;
        _categoryId = worker['category_id']?.toString();
        _workerHeadlineController.text = (worker['profession'] ?? '').toString();
        _workerBioController.text = (worker['bio'] ?? '').toString();
        _yearsController.text = (worker['experience_years'] ?? 0).toString();
        await _loadPortfolioImages(userId);
      } else {
        _portfolioImages = [];
      }
    } catch (error) {
      _showMessage('دریافت اطلاعات حساب انجام نشد: $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openAuth() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PhoneAuthScreen()),
    );
    if (!mounted) return;
    if (_signedIn) {
      await _loadProfile();
    } else {
      setState(() {});
    }
  }

  Future<void> _loadPortfolioImages(String userId) async {
    try {
      final images = await _mediaStorage.getWorkerPortfolioImages(userId);
      if (mounted) setState(() => _portfolioImages = images);
    } catch (_) {
      if (mounted) setState(() => _portfolioImages = []);
    }
  }

  Future<void> _addPortfolioImages() async {
    final user = _client.auth.currentUser;
    if (user == null || !_hasWorkerProfile) return;
    if (_portfolioImages.length >= MediaStorageService.maxWorkerPortfolioImages) {
      _showMessage('حداکثر ۱۲ تصویر نمونه‌کار قابل ثبت است.');
      return;
    }

    try {
      final picked = await _imagePicker.pickMultiImage(
        imageQuality: 70,
        maxWidth: 1280,
      );
      if (picked.isEmpty || !mounted) return;
      final remaining = MediaStorageService.maxWorkerPortfolioImages - _portfolioImages.length;
      final selected = picked.take(remaining).toList();
      setState(() => _saving = true);
      await _mediaStorage.addWorkerPortfolioImages(selected);
      await _loadPortfolioImages(user.id);
      if (picked.length > selected.length) {
        _showMessage('فقط $remaining تصویر دیگر قابل ثبت بود؛ تصاویر اضافی انتخاب نشدند.');
      } else {
        _showMessage('تصاویر نمونه‌کار بارگذاری شدند.');
      }
    } catch (error) {
      _showMessage(error is StateError
          ? error.message.toString()
          : 'بارگذاری تصاویر نمونه‌کار انجام نشد.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _removePortfolioImage(String path) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف تصویر نمونه‌کار'),
        content: const Text('این تصویر از نمونه‌کارهای شما حذف شود؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _mediaStorage.removeWorkerPortfolioImage(path);
      final userId = _client.auth.currentUser?.id;
      if (userId != null) await _loadPortfolioImages(userId);
      _showMessage('تصویر حذف شد.');
    } catch (_) {
      _showMessage('حذف تصویر انجام نشد. دوباره تلاش کنید.');
    }
  }

  Future<void> _chooseProfilePhoto() async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    try {
      final picked = await _imagePicker.pickImage(source: ImageSource.gallery, imageQuality: 82, maxWidth: 1200);
      if (picked == null) return;
      setState(() => _saving = true);
      final bytes = await picked.readAsBytes();
      final mimeType = picked.mimeType ?? 'image/jpeg';
      final extension = mimeType == 'image/png' ? 'png' : mimeType == 'image/webp' ? 'webp' : 'jpg';
      final path = '${user.id}/avatar_${DateTime.now().millisecondsSinceEpoch}.$extension';
      await _client.storage.from('profile-photos').uploadBinary(
        path, bytes,
        fileOptions: FileOptions(contentType: mimeType, upsert: true),
      );
      final url = _client.storage.from('profile-photos').getPublicUrl(path);
      await _client.from('profiles').upsert({'id': user.id, 'phone': user.phone, 'avatar_url': url}, onConflict: 'id');
      if (!mounted) return;
      setState(() => _avatarUrl = url);
      _showMessage('عکس پروفایل ذخیره شد.');
    } catch (error) {
      _showMessage('ذخیره عکس انجام نشد. ابتدا دستور SQL پوشه migrations را در Supabase اجرا کنید: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _chooseProfileLocation() async {
    final selected = await showIranLocationPicker(
      context,
      initialCityId: _selectedCityId,
    );
    if (selected == null || !mounted) return;
    setState(() {
      _selectedCityId = selected['city_id']?.toString();
      _cities = [{
        'id': selected['city_id'],
        'name': selected['city_name'],
        'province': selected['province_name'],
        'province_id': selected['province_id'],
      }];
      _hasProfile = false;
    });
  }

  Future<void> _saveBasicProfile() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _selectedCityId == null) {
      _showMessage('نام را وارد کنید و شهر را از فهرست انتخاب کنید.');
      return;
    }
    setState(() => _saving = true);
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw StateError('ابتدا وارد حساب کاربری شوید.');
      await _client.from('profiles').upsert({
        'id': user.id,
        'phone': user.phone,
        'display_name': name,
        'selected_city_id': _selectedCityId,
      }, onConflict: 'id');
      if (!mounted) return;
      setState(() => _hasProfile = true);
      _showMessage('اطلاعات کاربری ذخیره شد.');
    } catch (error) {
      _showMessage('ذخیره اطلاعات انجام نشد: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveWorkerProfile() async {
    final user = _client.auth.currentUser;
    final headline = _workerHeadlineController.text.trim();
    final years = int.tryParse(_yearsController.text.trim());
    if (user == null) {
      _showMessage('ابتدا وارد حساب کاربری شوید.');
      return;
    }
    if (!_hasProfile) {
      _showMessage('ابتدا نام و شهر حساب کاربری را ذخیره کنید.');
      return;
    }
    if (_categoryId == null || years == null || years < 0 || headline.isEmpty) {
      _showMessage('تخصص، عنوان شغلی و سابقه معتبر را وارد کنید.');
      return;
    }

    setState(() => _saving = true);
    try {
      final workerRow = await _client.from('worker_profiles').upsert({
        'user_id': user.id,
        'profession': '${_categories.firstWhere((item) => item['id'].toString() == _categoryId)['name']} - $headline',
        'bio': _workerBioController.text.trim(),
        'experience_years': years,
        'category_id': _categoryId,
      }, onConflict: 'user_id').select('id').single();

      final workerProfileId = workerRow['id'].toString();
      await _client.from('worker_cities').delete().eq('worker_id', workerProfileId);
      await _client.from('worker_cities').insert({
        'worker_id': workerProfileId,
        'city_id': _selectedCityId,
      });
      await _client.from('user_roles').upsert({
        'user_id': user.id,
        'role': 'worker',
      }, onConflict: 'user_id,role', ignoreDuplicates: true);

      if (!mounted) return;
      setState(() => _hasWorkerProfile = true);
      _showMessage('پروفایل استادکاری ذخیره شد.');
    } catch (error) {
      _showMessage('ذخیره پروفایل استادکاری انجام نشد: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _signOut() async {
    await _client.auth.signOut();
    if (!mounted) return;
    setState(() {
      _hasProfile = false;
      _hasWorkerProfile = false;
      _avatarUrl = null;
      _portfolioImages = [];
      _nameController.clear();
      _selectedCityId = null;
    });
  }

  void _showMessage(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_signedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('حساب کاربری')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(radius: 38, child: Icon(Icons.person_outline, size: 38)),
                const SizedBox(height: 16),
                const Text('برای ساخت حساب کاربری وارد شوید.', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(onPressed: _openAuth, child: const Text('ورود با شماره موبایل')),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('حساب کاربری')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Stack(
                          children: [
                            CircleAvatar(
                              radius: 32,
                              backgroundImage: _avatarUrl == null || _avatarUrl!.isEmpty ? null : NetworkImage(_avatarUrl!),
                              child: _avatarUrl == null || _avatarUrl!.isEmpty
                                  ? Icon(_hasWorkerProfile ? Icons.engineering : Icons.person, size: 30)
                                  : null,
                            ),
                            Positioned(
                              bottom: 0, right: 0,
                              child: InkWell(
                                onTap: _saving ? null : _chooseProfilePhoto,
                                borderRadius: BorderRadius.circular(20),
                                child: const CircleAvatar(radius: 12, child: Icon(Icons.camera_alt, size: 14)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _nameController.text.trim().isEmpty
                                    ? 'پروفایل شما'
                                    : _nameController.text.trim(),
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                _hasWorkerProfile ? 'استادکار' : 'کاربر',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              if (_selectedCityId != null)
                                Text(
                                  _cities
                                      .where((city) => city['id'].toString() == _selectedCityId)
                                      .map((city) => '${city['name']} - ${city['province'] ?? ''}')
                                      .firstOrNull ?? '',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'تازه‌سازی پروفایل',
                          onPressed: _loading || _saving ? null : _loadProfile,
                          icon: const Icon(Icons.refresh),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(child: Icon(Icons.person_outline)),
                          title: Text('اطلاعات کاربر', style: TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('برای همه کاربران فقط نام و شهر لازم است.'),
                        ),
                        Text('شماره موبایل: ${_client.auth.currentUser?.phone ?? ''}'),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _nameController,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(labelText: 'نام و نام خانوادگی'),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _saving ? null : _chooseProfileLocation,
                          icon: const Icon(Icons.location_on_outlined),
                          label: Text(_cities.isEmpty
                              ? 'انتخاب استان و شهر'
                              : '${_cities.first['name']} - ${_cities.first['province'] ?? ''}'),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: _saving ? null : _saveBasicProfile,
                          child: Text(_saving ? 'در حال ذخیره...' : 'ذخیره اطلاعات کاربری'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(child: Icon(Icons.engineering)),
                          title: const Text('پروفایل استادکار', style: TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(_hasWorkerProfile
                              ? 'پروفایل استادکاری شما ثبت شده است؛ می‌توانید آن را ویرایش کنید.'
                              : 'این فرم جداگانه است و فقط برای افرادی است که می‌خواهند استادکار معرفی شوند.'),
                        ),
                        if (!_hasProfile)
                          const Text('ابتدا نام و شهر را در بخش اطلاعات کاربر ذخیره کنید.'),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          value: _categoryId,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'تخصص اصلی'),
                          items: _categories
                              .map((item) => DropdownMenuItem<String>(
                                    value: item['id'].toString(),
                                    child: Text((item['display_name'] ?? item['name']).toString()),
                                  ))
                              .toList(),
                          onChanged: (value) => setState(() => _categoryId = value),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _workerHeadlineController,
                          decoration: const InputDecoration(labelText: 'عنوان شغلی (مثلاً تعمیرکار موتورسیکلت)'),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _yearsController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'سابقه کار به سال'),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _workerBioController,
                          minLines: 3,
                          maxLines: 5,
                          decoration: const InputDecoration(labelText: 'توضیحات و معرفی کوتاه (اختیاری)'),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton(
                          onPressed: _saving || !_hasProfile ? null : _saveWorkerProfile,
                          child: Text(_saving ? 'در حال ذخیره...' : 'ذخیره پروفایل استادکاری'),
                        ),
                        if (_hasWorkerProfile) ...[
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'نمونه‌کارهای شما',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text('${_portfolioImages.length}/۱۲'),
                            ],
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _saving || _portfolioImages.length >= 12
                                ? null
                                : _addPortfolioImages,
                            icon: const Icon(Icons.add_photo_alternate_outlined),
                            label: const Text('افزودن تصاویر نمونه‌کار'),
                          ),
                          const Text(
                            'حداکثر ۱۲ تصویر؛ حجم هر تصویر پس از فشرده‌سازی باید حداکثر ۵۱۲ کیلوبایت باشد.',
                            style: TextStyle(fontSize: 12, color: Colors.black54),
                          ),
                          if (_portfolioImages.isNotEmpty)
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _portfolioImages.length,
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                crossAxisSpacing: 8,
                                mainAxisSpacing: 8,
                              ),
                              itemBuilder: (context, index) {
                                final image = _portfolioImages[index];
                                return Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Image.network(
                                        image['url']!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => const ColoredBox(
                                          color: Color(0xFFECEFF1),
                                          child: Icon(Icons.broken_image_outlined),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 3,
                                      left: 3,
                                      child: IconButton(
                                        visualDensity: VisualDensity.compact,
                                        style: IconButton.styleFrom(
                                          backgroundColor: Colors.black54,
                                          foregroundColor: Colors.white,
                                        ),
                                        onPressed: _saving
                                            ? null
                                            : () => _removePortfolioImage(image['path']!),
                                        icon: const Icon(Icons.delete_outline, size: 18),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _signOut,
                  icon: const Icon(Icons.logout),
                  label: const Text('خروج از حساب'),
                ),
              ],
            ),
    );
  }
}

// User profile setup: basic user details and optional worker registration.
