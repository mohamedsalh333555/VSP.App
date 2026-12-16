import '../../../shared/widgets/vsp_auth_header.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import 'package:flutter/material.dart';
import '../../../core/ui/vsp_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../shared/widgets/custom_text_field.dart';
import '../../../shared/widgets/vsp_animated_button.dart';
import 'package:vsp_application/l10n/app_localizations.dart';
import '../../../core/utils/vsp_feedback.dart';
import '../widgets/forgot_password_dialog.dart';
import '../widgets/login_footer.dart';
import '../widgets/login_social_auth_row.dart';

class LoginScreen extends StatefulWidget {
 const LoginScreen({super.key});

 @override
 State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
 final _emailController = TextEditingController();
 final _passwordController = TextEditingController();
 bool _isLoading = false;
 bool _obscurePassword = true;

 @override
 void initState() {
 super.initState();
 // تم حذف فرض دور اللاعب ليتعرف النظام على دور المستخدم الحقيقي من قاعدة البيانات تلقائياً
 }

 @override
 void dispose() {
 _emailController.dispose();
 _passwordController.dispose();
 super.dispose();
 }



 void _handleLogin() async {
 // Basic Validation
 if (_emailController.text.trim().isEmpty || _passwordController.text.isEmpty) {
 HapticFeedback.heavyImpact();
 final isAr = Localizations.localeOf(context).languageCode == 'ar';
 VSPFeedback.showError(
 context,
 isAr ? 'يرجى إدخال البريد الإلكتروني وكلمة المرور' : 'Please enter email and password',
 );
 return;
 }

 final email = _emailController.text.trim();
 if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
   VSPFeedback.showError(context, AppLocalizations.of(context)!.invalidEmail);
   return;
 }

 HapticFeedback.mediumImpact();
 setState(() => _isLoading = true);
 
 final authProvider = Provider.of<AuthProvider>(context, listen: false);
 final success = await authProvider.signIn(
 email: email,
 password: _passwordController.text
 );
 
 if (!mounted) return;
 setState(() => _isLoading = false);

 if (success) {
 if (mounted) {
 HapticFeedback.lightImpact();
 // GoRouter handles declarative navigation to /, /verify-email, /onboarding, or /owner
 }
 } else {
 if (mounted) {
 HapticFeedback.vibrate();
 final isAr = Localizations.localeOf(context).languageCode == 'ar';
 final message = isAr
     ? 'تعذر تسجيل الدخول. راجع البريد وكلمة المرور أو جرّب مرة تانية.'
     : 'Could not sign in. Check your email and password or try again.';
 VSPFeedback.showError(context, message);
 }
 }
 }


 @override
 Widget build(BuildContext context) {
 final compact = MediaQuery.sizeOf(context).height < 700;
 return AnnotatedRegion<SystemUiOverlayStyle>(
 value: const SystemUiOverlayStyle(
 statusBarColor: Colors.transparent,
 statusBarIconBrightness: Brightness.light,
 systemNavigationBarColor: VSPColors.background,
 systemNavigationBarIconBrightness: Brightness.light,
 systemNavigationBarDividerColor: Colors.transparent,
 ),
 child: VSPScaffold(
 backgroundColor: VSPColors.background,
 body: Stack(
 children: [
 SafeArea(
 child: SingleChildScrollView(
 keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
 physics: const BouncingScrollPhysics(),
 padding: EdgeInsets.only(
 left: 24.0, 
 right: 24.0, 
 top: 0, 
 bottom: MediaQuery.of(context).padding.bottom + MediaQuery.of(context).viewInsets.bottom + 24,
 ),
 child: Column(
 crossAxisAlignment: CrossAxisAlignment.start,
 children: [
 const SizedBox(height: VSPSpacing.md),
 
 // Header Nav
              const VSPAuthHeader(showLogo: true),

 SizedBox(height: compact ? 16 : 32),

 Text(
 AppLocalizations.of(context)!.login,
 style: Theme.of(context).textTheme.displayLarge?.copyWith(
 fontSize: compact ? 38 : 48,
 height: 1.0,
 ),
 ),

 SizedBox(height: compact ? 24 : 48),

 // Login Fields with Header
 Row(
 children: [
 Container(
 width: 4,
 height: 20,
 decoration: BoxDecoration(
 color: VSPColors.accent,
 borderRadius: BorderRadius.circular(VSPRadius.xs),
 ),
 ),
 const SizedBox(width: VSPSpacing.md),
 Expanded(
 child: Text(
 AppLocalizations.of(context)!.credentialAccess,
 style: Theme.of(context).textTheme.titleSmall?.copyWith(
 letterSpacing: 1.1,
 color: VSPColors.textPrimary,
 ),
 ),
 ),
 ],
 ),

 SizedBox(height: compact ? 12 : 24),

 CustomTextField(
 controller: _emailController,
 hintText: AppLocalizations.of(context)!.emailAddress,
 keyboardType: TextInputType.emailAddress,
 textInputAction: TextInputAction.next,
 prefixIcon: Iconsax.sms_copy,
 ),
 SizedBox(height: compact ? 12 : 16),
 CustomTextField(
 controller: _passwordController,
 hintText: AppLocalizations.of(context)!.password,
 obscureText: _obscurePassword,
 textInputAction: TextInputAction.done,
 onFieldSubmitted: (_) {
 if (!_isLoading) _handleLogin();
 },
 prefixIcon: Iconsax.lock_copy,
 suffixIcon: IconButton(
 tooltip: Localizations.localeOf(context).languageCode == 'ar'
     ? (_obscurePassword ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور')
     : (_obscurePassword ? 'Show password' : 'Hide password'),
 icon: Icon(
 _obscurePassword ? Iconsax.eye_slash_copy : Iconsax.eye_copy,
 color: VSPColors.textSecondary,
 size: 20,
 ),
 onPressed: () {
 setState(() {
 _obscurePassword = !_obscurePassword;
 });
 },
 ),
 ),

 
  const SizedBox(height: VSPSpacing.md),
  Align(
  alignment: AlignmentDirectional.centerEnd,
  child: TextButton(
  onPressed: () => ForgotPasswordDialog.show(context),
  child: Text(
  AppLocalizations.of(context)!.forgotPassword,
  style: Theme.of(context).textTheme.labelMedium?.copyWith(
  color: VSPColors.accent,
  fontWeight: FontWeight.bold,
  ),
  ),
  ),
  ),

 SizedBox(height: compact ? 12 : 32),

  VSPAnimatedButton(
    text: AppLocalizations.of(context)!.login,
    onPressed: () {
      if (_isLoading) return;
      _handleLogin();
    },
    isLoading: _isLoading,
  ),

  SizedBox(height: compact ? 16 : 30),

  // ── Divider ──
  Row(
    children: [
      const Expanded(child: Divider(color: VSPColors.borderLight, thickness: 1)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          AppLocalizations.of(context)!.orContinueWith,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: VSPColors.textSecondary.withValues(alpha: 0.6),
              ),
        ),
      ),
      const Expanded(child: Divider(color: VSPColors.borderLight, thickness: 1)),
    ],
  ),

  SizedBox(height: compact ? 12 : 20),

  LoginSocialAuthRow(
    isLoading: _isLoading,
    onLoadingChanged: (val) => setState(() => _isLoading = val),
  ),

  SizedBox(height: compact ? 16 : 32),

  const LoginFooter(),

  SizedBox(height: compact ? 16 : 40),
],
),
),
),
],
),
),
);
}
}
