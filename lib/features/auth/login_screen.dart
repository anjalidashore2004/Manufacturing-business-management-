import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool isPasswordVisible = false;
  bool rememberMe = true;
  bool isLoading = false;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  static const Color navy = AppConstants.primaryColor;
  static const Color background = AppConstants.backgroundColor;

  FirebaseAuth get auth => FirebaseAuth.instance;

  // ------------------------------------------------------------
  // COMMON MESSAGE
  // ------------------------------------------------------------

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  // ------------------------------------------------------------
  // FIREBASE AUTH ERROR HANDLING
  // ------------------------------------------------------------

  String _firebaseError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No account found with this email address.';

      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email address or password.';

      case 'invalid-email':
        return 'Please enter a valid email address.';

      case 'user-disabled':
        return 'This Firebase account has been disabled. Contact your administrator.';

      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';

      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';

      case 'operation-not-allowed':
        return 'Email/password authentication is not enabled in Firebase.';

      default:
        return e.message ?? 'Login failed. Please try again.';
    }
  }

  // ------------------------------------------------------------
  // EMAIL VALIDATION
  // ------------------------------------------------------------

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email address.';
    }

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())) {
      return 'Please enter a valid email address.';
    }

    return null;
  }

  // ------------------------------------------------------------
  // PASSWORD VALIDATION
  // ------------------------------------------------------------

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password.';
    }

    return null;
  }

  // ------------------------------------------------------------
  // FORGOT PASSWORD
  // ------------------------------------------------------------

  Future<void> _forgotPassword() async {
    final email = emailController.text.trim().toLowerCase();

    if (email.isEmpty) {
      _showMessage('Please enter your registered email address.');
      return;
    }

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      _showMessage('Please enter a valid email address.');
      return;
    }

    setState(() => isLoading = true);

    try {
      await auth.sendPasswordResetEmail(email: email);

      if (!mounted) return;

      _showMessage('Password reset link sent. Please check your email inbox.');
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showMessage(_firebaseError(e));
    } catch (e) {
      if (!mounted) return;
      _showMessage('Unable to send reset email. Please try again.');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // ------------------------------------------------------------
  // VERIFY ACCOUNT ROLE AND STATUS IN FIRESTORE
  // ------------------------------------------------------------

  Future<String?> _validateUserAccount(User user) async {
    final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

    if (!doc.exists) {
      return 'Your account profile was not found. Please contact your administrator.';
    }

    final data = doc.data();

    if (data == null) {
      return 'Unable to read your account profile.';
    }

    // Check whether the account is active.
    if (data['isActive'] == false) {
      return 'Your account is inactive. Please contact your administrator.';
    }

    // Do not allow incomplete registrations.
    if (data['registrationComplete'] == false) {
      return 'Your account setup is incomplete. Please contact your administrator.';
    }

    // Only company-approved account roles are allowed.
    final role = (data['role'] ?? '').toString().trim().toLowerCase();

    const allowedRoles = {'admin', 'employee', 'customer'};

    if (!allowedRoles.contains(role)) {
      return 'Your account does not have an authorized role. Please contact your administrator.';
    }

    // Update last login information.
    await doc.reference.set({'lastLoginAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));

    return null;
  }

  // ------------------------------------------------------------
  // EMAIL AND PASSWORD LOGIN
  // ------------------------------------------------------------

  Future<void> _signInWithEmail() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    try {
      final credential = await auth.signInWithEmailAndPassword(email: emailController.text.trim().toLowerCase(), password: passwordController.text);

      final user = credential.user;

      if (user == null) {
        throw Exception('Unable to sign in. Please try again.');
      }

      // Verify the account against the Firestore user profile.
      final accountError = await _validateUserAccount(user);

      if (accountError != null) {
        await auth.signOut();

        if (!mounted) return;
        _showMessage(accountError);
        return;
      }
      // Save Remember Me preference after successful account verification.
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('rememberMe', rememberMe);
      } catch (e) {
        debugPrint('Unable to save Remember Me preference: $e');
      }
      if (!mounted) return;

      _showMessage('Login successful! Welcome to Manufacturing Business Management System.');

      // Your existing Firebase authentication listener / AppShell
      // should handle navigation after successful login.
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showMessage(_firebaseError(e));
    } catch (e) {
      // Do not leave a user signed in if account verification failed.
      if (auth.currentUser != null) {
        await auth.signOut();
      }

      if (!mounted) return;

      _showMessage('Unable to verify your account. Please check your connection or contact your administrator.');

      debugPrint('Login error: $e');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
  // MAIN SCREEN
  // ------------------------------------------------------------

  static const Color _ink = Color(0xFF0E2038);
  static const Color _amber = Color(0xFFF2B233);
  static const Color _muted = Color(0xFF5F6B7A);
  static const Color _line = Color(0xFFD8DEE7);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 850;

            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(isDesktop ? 32 : 16),
                child: Container(
                  constraints: BoxConstraints(maxWidth: isDesktop ? 1080 : 480),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _line),
                    boxShadow: const [BoxShadow(color: Color.fromRGBO(14, 32, 56, 0.12), blurRadius: 48, offset: Offset(0, 20))],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: isDesktop
                      ? IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(flex: 11, child: _buildBrandPanel()),
                              Expanded(flex: 10, child: _buildLoginForm()),
                            ],
                          ),
                        )
                      : _buildLoginForm(),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // BRAND PANEL
  // ------------------------------------------------------------

  Widget _buildBrandPanel() {
    return Container(
      constraints: const BoxConstraints(minHeight: 660),
      color: _ink,
      child: CustomPaint(
        painter: const _BlueprintPainter(),
        child: Padding(
          padding: const EdgeInsets.all(48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  _logo(),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Manufacturing',
                          style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
                        ),
                        Text('Business Management System', style: TextStyle(color: Colors.white70, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Manage operations.\nStay connected.\nWork smarter.',
                      style: TextStyle(color: Colors.white, fontSize: 36, height: 1.2, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                    ),
                    const SizedBox(height: 18),
                    Container(width: 56, height: 4, color: _amber),
                    const SizedBox(height: 18),
                    const Text('A centralized workspace to manage tasks, coordinate communication and monitor daily business activities.', style: TextStyle(color: Colors.white70, fontSize: 15, height: 1.6)),
                    const SizedBox(height: 32),
                    _feature(Icons.dashboard_outlined, 'Business Dashboard'),
                    _feature(Icons.task_alt_rounded, 'Task Management'),
                    _feature(Icons.chat_outlined, 'Live Chat & Notifications'),
                    _feature(Icons.security_outlined, 'Secure Account Access'),
                  ],
                ),
              ),
              Text('© ${DateTime.now().year} Manufacturing Business Management System. All rights reserved.', style: const TextStyle(color: Colors.white54, fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _logo() {
    return Container(
      height: 52,
      width: 52,
      decoration: BoxDecoration(color: _amber, borderRadius: BorderRadius.circular(12)),
      child: const Icon(Icons.factory_outlined, color: _ink, size: 30),
    );
  }

  Widget _feature(IconData icon, String title) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Colors.white12)),
      ),
      child: Row(
        children: [
          Icon(icon, color: _amber, size: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // LOGIN FORM
  // ------------------------------------------------------------

  Widget _buildLoginForm() {
    final isCompact = MediaQuery.of(context).size.width < 850;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isCompact ? 24 : 48, vertical: isCompact ? 32 : 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isCompact) ...[
                  Align(alignment: Alignment.centerLeft, child: _logo()),
                  const SizedBox(height: 14),
                  const Text(
                    'Manufacturing Business Management System',
                    style: TextStyle(color: _muted, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 28),
                ],
                const Text(
                  'Welcome back',
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: _ink, letterSpacing: -0.5),
                ),
                const SizedBox(height: 8),
                const Text('Sign in to access your business workspace.', style: TextStyle(fontSize: 14, color: _muted)),
                const SizedBox(height: 32),

                // EMAIL FIELD
                TextFormField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: _validateEmail,
                  decoration: _inputDecoration(label: 'Email address', hint: 'Enter your registered email address', icon: Icons.email_outlined),
                ),
                const SizedBox(height: 18),

                // PASSWORD FIELD
                TextFormField(
                  controller: passwordController,
                  obscureText: !isPasswordVisible,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) {
                    if (!isLoading) {
                      _signInWithEmail();
                    }
                  },
                  validator: _validatePassword,
                  decoration: _inputDecoration(label: 'Password', hint: 'Enter your password', icon: Icons.lock_outline).copyWith(
                    suffixIcon: IconButton(
                      tooltip: isPasswordVisible ? 'Hide password' : 'Show password',
                      onPressed: () {
                        setState(() {
                          isPasswordVisible = !isPasswordVisible;
                        });
                      },
                      icon: Icon(isPasswordVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: _muted),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // REMEMBER ME AND FORGOT PASSWORD
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: rememberMe,
                          activeColor: navy,
                          onChanged: (value) {
                            setState(() {
                              rememberMe = value ?? false;
                            });
                          },
                        ),
                        const Text('Remember me', style: TextStyle(fontSize: 13, color: _ink)),
                      ],
                    ),
                    TextButton(
                      onPressed: isLoading ? null : _forgotPassword,
                      child: const Text(
                        'Forgot password?',
                        style: TextStyle(color: navy, fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // SIGN IN BUTTON
                SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : _signInWithEmail,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: navy,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: navy.withValues(alpha: 0.65),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: isLoading ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)) : const Text('Sign in', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(height: 28),
                const Divider(color: _line),
                const SizedBox(height: 16),

                // SECURE LOGIN FOOTER
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.shield_outlined, color: Color(0xFF2E7D4F), size: 17),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text('Your business data stays protected', style: TextStyle(color: _muted, fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // INPUT DECORATION
  // ------------------------------------------------------------

  InputDecoration _inputDecoration({required String label, required String hint, required IconData icon}) {
    OutlineInputBorder outline(Color color, [double width = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: color, width: width),
    );
    const error = Color(0xFFB3261E);

    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: _muted, size: 21),
      filled: true,
      fillColor: const Color(0xFFF7F9FC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: outline(_line),
      enabledBorder: outline(_line),
      focusedBorder: outline(navy, 2),
      errorBorder: outline(error),
      focusedErrorBorder: outline(error, 2),
    );
  }
}

// Faint engineering-drawing grid behind the brand panel.
class _BlueprintPainter extends CustomPainter {
  const _BlueprintPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final minor = Paint()..color = const Color(0x0DFFFFFF);
    final major = Paint()..color = const Color(0x1AFFFFFF);

    for (var i = 0; i * 24.0 <= size.width; i++) {
      canvas.drawLine(Offset(i * 24.0, 0), Offset(i * 24.0, size.height), i % 5 == 0 ? major : minor);
    }
    for (var i = 0; i * 24.0 <= size.height; i++) {
      canvas.drawLine(Offset(0, i * 24.0), Offset(size.width, i * 24.0), i % 5 == 0 ? major : minor);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
