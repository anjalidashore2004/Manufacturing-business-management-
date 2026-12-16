import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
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

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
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

      _showMessage(
        'Password reset link sent. Please check your email inbox.',
      );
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

    const allowedRoles = {
      'admin',
      'employee',
      'customer',
    };

    if (!allowedRoles.contains(role)) {
      return 'Your account does not have an authorized role. Please contact your administrator.';
    }

    // Update last login information.
    await doc.reference.set({
      'lastLoginAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return null;
  }

  // ------------------------------------------------------------
  // EMAIL AND PASSWORD LOGIN
  // ------------------------------------------------------------

  Future<void> _signInWithEmail() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    try {
      final credential = await auth.signInWithEmailAndPassword(
        email: emailController.text.trim().toLowerCase(),
        password: passwordController.text,
      );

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

      if (!mounted) return;

      _showMessage(
        'Login successful! Welcome to Manufacturing Business Management System.',
      );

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

      _showMessage(
        'Unable to verify your account. Please check your connection or contact your administrator.',
      );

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

  // ------------------------------------------------------------
  // MAIN SCREEN
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 850;

          return Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(isDesktop ? 35 : 20),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 1100),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color.fromRGBO(20, 43, 74, 0.10),
                      blurRadius: 35,
                      offset: Offset(0, 15),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: isDesktop
                    ? Row(
                        children: [
                          Expanded(child: _buildBrandPanel()),
                          Expanded(child: _buildLoginForm()),
                        ],
                      )
                    : _buildLoginForm(),
              ),
            ),
          );
        },
      ),
    );
  }

  // ------------------------------------------------------------
  // BRAND PANEL
  // ------------------------------------------------------------

  Widget _buildBrandPanel() {
    return Container(
      constraints: const BoxConstraints(minHeight: 650),
      padding: const EdgeInsets.all(45),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF102440),
            Color(0xFF244D79),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 60,
                width: 60,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white24),
                ),
                child: const Icon(
                  Icons.factory_outlined,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(height: 25),
              const Text(
                'MANUFACTURING',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Business Management System',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Manufacturing Operations & Management',
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Manage operations.\nStay connected. Work smarter.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  height: 1.35,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'A centralized workspace to manage tasks, '
                'coordinate communication and monitor daily business activities.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                  height: 1.7,
                ),
              ),
              const SizedBox(height: 35),
              _feature(
                Icons.dashboard_outlined,
                'Business Dashboard',
              ),
              _feature(
                Icons.task_alt_rounded,
                'Task Management',
              ),
              _feature(
                Icons.chat_outlined,
                'Live Chat & Notifications',
              ),
              _feature(
                Icons.security_outlined,
                'Secure Account Access',
              ),
            ],
          ),
          const Text(
            '© 2026 Manufacturing Business Management System. All rights reserved.',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _feature(IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 21),
          const SizedBox(width: 14),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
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
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 35,
        vertical: 45,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (MediaQuery.of(context).size.width < 850) ...[
                  const Icon(
                    Icons.factory_outlined,
                    color: navy,
                    size: 45,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'MANUFACTURING',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: navy,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 30),
                ],

                const Text(
                  'Welcome back!',
                  style: TextStyle(
                    fontSize: 29,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),

                const SizedBox(height: 9),

                const Text(
                  'Sign in to access your business workspace.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.black54,
                  ),
                ),

                const SizedBox(height: 35),

                // EMAIL FIELD
                TextFormField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: _validateEmail,
                  decoration: _inputDecoration(
                    label: 'Email Address',
                    hint: 'Enter your registered email address',
                    icon: Icons.email_outlined,
                  ),
                ),

                const SizedBox(height: 20),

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
                  decoration: _inputDecoration(
                    label: 'Password',
                    hint: 'Enter your password',
                    icon: Icons.lock_outline,
                  ).copyWith(
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() {
                          isPasswordVisible = !isPasswordVisible;
                        });
                      },
                      icon: Icon(
                        isPasswordVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      ),
                    ),
                  ),
                ),

                // REMEMBER ME AND FORGOT PASSWORD
                const SizedBox(height: 10),

                Row(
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
                    const Text(
                      'Remember me',
                      style: TextStyle(fontSize: 13),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: isLoading ? null : _forgotPassword,
                      child: const Text(
                        'Forgot Password?',
                        style: TextStyle(
                          color: navy,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                // SIGN IN BUTTON
                SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : _signInWithEmail,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: navy,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'Sign In',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 28),

                // SECURE LOGIN FOOTER
                const Row(
                  children: [
                    Expanded(child: Divider()),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'SECURE LOGIN',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                    Expanded(child: Divider()),
                  ],
                ),

                const SizedBox(height: 20),

                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: Colors.green,
                      size: 17,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Your business data stays protected',
                      style: TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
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

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: navy),
      filled: true,
      fillColor: const Color(0xFFF8F9FC),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 18,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFE1E5EC),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFFE1E5EC),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: navy,
          width: 1.5,
        ),
      ),
    );
  }
}
