
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/firestore_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final AuthService authService = AuthService();
  final FirestoreService firestoreService = FirestoreService();

  bool obscurePassword = true;
  bool isLoading = false;

  // false = User Login
  // true = Officer Login
  bool isOfficerLogin = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // EMAIL AND PASSWORD LOGIN

  Future<void> login() async {
    if (emailController.text.trim().isEmpty ||
        passwordController.text.isEmpty) {
      showMessage('Please enter email and password.');
      return;
    }

    setState(() => isLoading = true);

    try {
      final credential = await authService.loginWithEmail(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      final user = credential.user;

      if (user == null) {
        showMessage('Unable to login. Please try again.');
        return;
      }

      // EMAIL VERIFICATION

      await user.reload();

      final refreshedUser = FirebaseAuth.instance.currentUser;

      if (refreshedUser == null || !refreshedUser.emailVerified) {
        await authService.logout();

        showMessage(
          'Please verify your email before logging in.',
        );

        return;
      }

      // CHECK ACCOUNT ROLE

      final bool accountIsOfficer =
      await firestoreService.isApprovedOfficer();

      if (!mounted) return;

      // OFFICER LOGIN

      if (isOfficerLogin) {
        if (!accountIsOfficer) {
          await authService.logout();

          if (!mounted) return;

          showMessage(
            'This account is not registered as an officer.',
          );

          return;
        }

        showMessage('Officer login successful!');
        context.go('/officer-dashboard');
        return;
      }

      // USER LOGIN

      if (accountIsOfficer) {
        await authService.logout();

        if (!mounted) return;

        showMessage(
          'This is an officer account. Please select Officer Login.',
        );

        return;
      }

      showMessage('Login successful!');
      context.go('/home');

    } on FirebaseAuthException catch (e) {
      debugPrint('LOGIN ERROR: ${e.code} - ${e.message}');

      showMessage(e.message ?? 'Login failed.');
    } catch (e) {
      debugPrint('LOGIN ERROR: $e');

      showMessage('Something went wrong. Please try again.');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // GOOGLE LOGIN - USERS ONLY

  Future<void> googleLogin() async {
    if (isOfficerLogin) return;

    setState(() => isLoading = true);

    try {
      await authService.signInWithGoogle();

      if (!mounted) return;

      final bool accountIsOfficer =
      await firestoreService.isApprovedOfficer();

      if (!mounted) return;

      if (accountIsOfficer) {
        await authService.logout();

        if (!mounted) return;

        showMessage(
          'Please use Officer Login for this account.',
        );

        return;
      }

      showMessage('Google login successful!');
      context.go('/home');

    } on FirebaseAuthException catch (e) {
      debugPrint('GOOGLE FIREBASE ERROR: ${e.code} - ${e.message}');

      showMessage('Google Login Error: ${e.message}');

    } catch (e, stackTrace) {
      debugPrint('GOOGLE SIGN-IN ERROR: $e');
      debugPrintStack(stackTrace: stackTrace);

      showMessage('Google Sign-In failed: $e');

    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // FORGOT PASSWORD

  Future<void> forgotPassword() async {
    final email = emailController.text.trim();

    if (email.isEmpty) {
      showMessage('Enter your email address first.');
      return;
    }

    try {
      await authService.resetPassword(email);

      showMessage('Password reset email sent.');

    } on FirebaseAuthException catch (e) {
      debugPrint('PASSWORD RESET ERROR: ${e.code} - ${e.message}');

      showMessage(e.message ?? 'Unable to send reset email.');

    } catch (e) {
      debugPrint('PASSWORD RESET ERROR: $e');

      showMessage('Something went wrong: $e');
    }
  }

  // LOGIN MODE SELECTOR

  Widget loginModeSelector() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: _modeButton(
              title: 'User Login',
              icon: Icons.person_outline,
              selected: !isOfficerLogin,
              onTap: () {
                setState(() {
                  isOfficerLogin = false;
                });
              },
            ),
          ),

          const SizedBox(width: 5),

          Expanded(
            child: _modeButton(
              title: 'Officer Login',
              icon: Icons.admin_panel_settings_outlined,
              selected: isOfficerLogin,
              onTap: () {
                setState(() {
                  isOfficerLogin = true;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeButton({
    required String title,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 13,
          horizontal: 8,
        ),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 19,
              color: selected
                  ? Colors.white
                  : AppColors.textGrey,
            ),

            const SizedBox(width: 7),

            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  color: selected
                      ? Colors.white
                      : AppColors.textGrey,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(25),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.shield_outlined,
                  size: 75,
                  color: AppColors.primary,
                ),

                const SizedBox(height: 15),

                Text(
                  'Welcome to HerGuard',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),

                const SizedBox(height: 8),

                const Text(
                  'Safe. Heard. Protected.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textGrey,
                  ),
                ),

                const SizedBox(height: 30),

                // USER / OFFICER SELECTOR

                loginModeSelector(),

                const SizedBox(height: 25),

                Text(
                  isOfficerLogin
                      ? 'Officer Portal'
                      : 'User Account',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  isOfficerLogin
                      ? 'Sign in with your officer account.'
                      : 'Sign in to access your HerGuard account.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textGrey,
                  ),
                ),

                const SizedBox(height: 25),

                // EMAIL FIELD

                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 18),

                // PASSWORD FIELD

                TextField(
                  controller: passwordController,
                  obscureText: obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() {
                          obscurePassword = !obscurePassword;
                        });
                      },
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),

                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: isLoading ? null : forgotPassword,
                    child: const Text('Forgot Password?'),
                  ),
                ),

                const SizedBox(height: 10),

                // LOGIN BUTTON

                ElevatedButton(
                  onPressed: isLoading ? null : login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(16),
                  ),
                  child: isLoading
                      ? const CircularProgressIndicator(
                    color: Colors.white,
                  )
                      : Text(
                    isOfficerLogin
                        ? 'Officer Login'
                        : 'Login',
                  ),
                ),

                // GOOGLE LOGIN - USER ONLY

                if (!isOfficerLogin) ...[
                  const SizedBox(height: 18),

                  OutlinedButton.icon(
                    onPressed: isLoading ? null : googleLogin,
                    icon: const Icon(
                      Icons.g_mobiledata,
                      size: 30,
                    ),
                    label: const Text('Continue with Google'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.all(14),
                    ),
                  ),
                ],

                // REGISTER - BOTH USER AND OFFICER

                const SizedBox(height: 15),

                TextButton(
                  onPressed: isLoading
                      ? null
                      : () => context.push('/register'),
                  child: Text(
                    isOfficerLogin
                        ? "Don't have an officer account? Register"
                        : "Don't have an account? Register",
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
