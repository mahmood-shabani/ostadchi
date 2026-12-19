import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_config.dart';

class PhoneAuthScreen extends StatefulWidget {
  const PhoneAuthScreen({super.key});

  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  bool _otpSent = false;
  bool _busy = false;
  bool _acceptedTerms = false;
  bool _acceptedPrivacy = false;

  static const String _termsVersion = '1.0.0';
  static const String _privacyVersion = '1.0.0';
  static const String _termsUrl = 'https://maharatoniaz.ir/terms';
  static const String _privacyUrl = 'https://maharatoniaz.ir/privacy';

  Future<void> _openLegalDocument(String url) async {
    final opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!opened && mounted) _message('باز کردن صفحه ممکن نشد. اتصال اینترنت را بررسی کنید.');
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (!_acceptedTerms || !_acceptedPrivacy) {
      _message('برای ادامه، شرایط استفاده و سیاست حفظ حریم خصوصی را بپذیرید.');
      return;
    }
    if (!AppConfig.isSupabaseConfigured) {
      _message('اتصال سامانه هنوز تنظیم نشده است. ورود پیامکی فعلاً فعال نیست.');
      return;
    }
    final phone = _phoneController.text.trim();
    if (!phone.startsWith('+') || phone.length < 10) {
      _message('شماره را با پیش‌شماره کشور وارد کنید؛ مانند ‎+98912xxxxxxx');
      return;
    }
    setState(() => _busy = true);
    try {
      await Supabase.instance.client.auth.signInWithOtp(phone: phone);
      if (!mounted) return;
      setState(() => _otpSent = true);
      _message('کد تأیید ارسال شد.');
    } catch (_) {
      _message('ارسال کد تأیید ناموفق بود؛ دوباره تلاش کنید.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyOtp() async {
    if (!AppConfig.isSupabaseConfigured) return;
    final phone = _phoneController.text.trim();
    final token = _otpController.text.trim();
    if (token.length != 6) {
      _message('کد شش‌رقمی را وارد کنید.');
      return;
    }
    setState(() => _busy = true);
    try {
      final response = await Supabase.instance.client.auth.verifyOTP(
        phone: phone,
        token: token,
        type: OtpType.sms,
      );
      final user = response.user;
      if (user != null) {
        await Supabase.instance.client.from('profiles').upsert({
          'id': user.id,
          'phone': user.phone,
          'terms_version': _termsVersion,
          'privacy_version': _privacyVersion,
          'legal_accepted_at': DateTime.now().toUtc().toIso8601String(),
        }, onConflict: 'id');
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      _message('کد تأیید معتبر نیست یا ورود انجام نشد.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ورود یا ثبت‌نام')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(Icons.lock_person_outlined, size: 64),
          const SizedBox(height: 16),
          const Text(
            'با شماره تلفن وارد مهارت و نیاز شوید',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          const Text(
            'برای مشاهده استادکارها ثبت‌نام لازم نیست. ورود زمانی لازم می‌شود که بخواهید درخواست ثبت کنید یا با متخصص ارتباط بگیرید.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'شماره تلفن همراه',
              hintText: '+98912xxxxxxx',
              prefixIcon: Icon(Icons.phone_android),
            ),
          ),
          const SizedBox(height: 14),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _acceptedTerms,
            onChanged: _busy ? null : (value) => setState(() => _acceptedTerms = value ?? false),
            title: const Text('شرایط استفاده از مهارت و نیاز را می‌پذیرم.'),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _openLegalDocument(_termsUrl),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('مطالعه شرایط و قوانین استفاده'),
            ),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _acceptedPrivacy,
            onChanged: _busy ? null : (value) => setState(() => _acceptedPrivacy = value ?? false),
            title: const Text('سیاست حفظ حریم خصوصی را خوانده‌ام و می‌پذیرم.'),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _openLegalDocument(_privacyUrl),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('مطالعه سیاست حفظ حریم خصوصی'),
            ),
          ),
          if (_otpSent) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _otpController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                labelText: 'کد تأیید پیامک‌شده',
                prefixIcon: Icon(Icons.password),
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy || !_acceptedTerms || !_acceptedPrivacy ? null : (_otpSent ? _verifyOtp : _sendOtp),
            child: _busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_otpSent ? 'تأیید و ورود' : 'ارسال کد تأیید'),
          ),
          if (_otpSent)
            TextButton(
              onPressed: _busy || !_acceptedTerms || !_acceptedPrivacy ? null : _sendOtp,
              child: const Text('ارسال دوباره کد'),
            ),
        ],
      ),
    );
  }
}
