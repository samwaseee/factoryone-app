// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app_routes.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/constants/app_roles.dart';
import '../../../core/theme/app_theme.dart';
import '../controllers/auth_controller.dart';
import '../models/static_demo_accounts.dart';
import '../models/user.dart';

class LoginView extends StatefulWidget {
  const LoginView({
    super.key,
    this.showDemoAccounts,
    this.demoPassword,
  });

  final bool? showDemoAccounts;
  final String? demoPassword;

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String? _selectedDemoEmail;

  final AuthController _authController = Get.find<AuthController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _authController.clearLoginErrors();
      _authController.clearUserSessionData();
      _authController.currentUser.value = null;
      _authController.wakeServer();
    });
  }

  @override
  void dispose() {
    _authController.clearLoginErrors();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      _authController.login(
        _emailController.text.trim(),
        _passwordController.text,
      );
    }
  }

  void _autofillDemoAccount(DemoAccount account) {
    final passwordToFill = (widget.demoPassword ?? kDemoPassword).trim().isNotEmpty
        ? (widget.demoPassword ?? kDemoPassword)
        : kDemoPassword;
    setState(() {
      _selectedDemoEmail = account.email;
      _emailController.text = account.email;
      _passwordController.text = passwordToFill;
    });
    _authController.clearLoginErrors();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showDemoAccounts = widget.showDemoAccounts ??
        (widget.demoPassword?.isNotEmpty ?? AppConfig.showDemoAccounts);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Brand Header Icon
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.asset(
                          'assets/icon/icon.png',
                          width: 72,
                          height: 72,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'FactoryOne',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Enterprise Sales & Inventory Management',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Missing API Base URL Warning
                    if (AppConfig.isApiBaseUrlMissing) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.errorColor.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: AppTheme.errorColor,
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'API_BASE_URL not set',
                                style: TextStyle(
                                  color: AppTheme.errorColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Server Wakeup & Readiness Banner
                    Obx(() {
                      final status = _authController.serverStatus.value;
                      if (AppConfig.isApiBaseUrlMissing) {
                        return const SizedBox.shrink();
                      }

                      if (status.isChecking) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.borderColor),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Waking up the server, this can take up to a minute...',
                                  style: TextStyle(
                                    color: theme.colorScheme.primary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      } else if (status.isUnreachable) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.errorContainer,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.errorColor.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.cloud_off_rounded,
                                color: AppTheme.errorColor,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Server is not responding',
                                  style: TextStyle(
                                    color: AppTheme.errorColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: _authController.wakeServer,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    }),

                    // Error Message / Calm Info Banner for 403 Codes
                    Obx(() {
                      final error = _authController.loginErrorMessage.value;
                      final code = _authController.authErrorCode.value;
                      if (error == null || error.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      final isInfo = code == 'ACCOUNT_PENDING' ||
                          code == 'ACCOUNT_REJECTED' ||
                          code == 'ACCOUNT_DISABLED';
                      final bg = isInfo ? AppTheme.infoContainer : AppTheme.errorContainer;
                      final fg = isInfo ? AppTheme.infoColor : AppTheme.errorColor;
                      final icon = isInfo ? Icons.info_outline_rounded : Icons.error_outline_rounded;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: fg.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            Icon(icon, color: fg),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                error,
                                style: TextStyle(
                                  color: fg,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),

                    // Login Credentials Form Fields
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.text,
                      textInputAction: TextInputAction.next,
                      style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Email or Employee ID',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Email or Employee ID is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary),
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Password is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    // Submit Button
                    Obx(() {
                      final loading = _authController.isLoading.value;
                      final isServerReady = _authController.serverStatus.value.isReady;
                      final canSignIn = isServerReady && !loading && !AppConfig.isApiBaseUrlMissing;

                      return FilledButton(
                        onPressed: canSignIn ? _submit : null,
                        child: loading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Sign In'),
                      );
                    }),

                    const SizedBox(height: 12),
                    Center(
                      child: TextButton(
                        onPressed: () => Get.toNamed<void>(AppRoutes.register),
                        child: const Text('Create account'),
                      ),
                    ),

                    // Modernized Demo Accounts Section
                    if (showDemoAccounts) ...[
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          const Expanded(child: Divider()),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'DEMO ACCOUNTS',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: AppTheme.textSecondary,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ),
                          const Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Demo Accounts',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap a role chip below to auto-fill demo credentials:',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Restored & Visually Highlighted Demo Account Chips
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: kStaticDemoAccounts.map((account) {
                          final color = account.role.color;
                          final isSelected = _selectedDemoEmail == account.email;

                          return ActionChip(
                            avatar: CircleAvatar(
                              backgroundColor: isSelected ? color : color.withValues(alpha: 0.15),
                              child: isSelected
                                  ? const Icon(Icons.check_rounded, size: 12, color: Colors.white)
                                  : Text(
                                      account.role.displayName[0].toUpperCase(),
                                      style: TextStyle(
                                        color: color,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                            label: Text(
                              '${account.role.displayName} (${account.name})',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                color: isSelected ? color : AppTheme.textPrimary,
                              ),
                            ),
                            backgroundColor: isSelected ? color.withValues(alpha: 0.1) : Colors.white,
                            side: BorderSide(
                              color: isSelected ? color : AppTheme.borderColor,
                              width: isSelected ? 1.5 : 1.0,
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            onPressed: () => _autofillDemoAccount(account),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
