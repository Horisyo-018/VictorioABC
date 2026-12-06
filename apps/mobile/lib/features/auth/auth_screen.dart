import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/config/app_strings.dart';
import '../../core/config/models.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/clinical_tag.dart';
import '../../core/widgets/ios_motion.dart';
import '../../core/widgets/vabc_card.dart';
import '../../core/widgets/victorio_logo.dart';
import '../branches/victorio_near_me_sheet.dart';
import '../legal/privacy_policy_screen.dart';
import '../profile/profile_screen.dart';

enum _AuthView { welcome, signIn, signUp }

/// Welcome landing screen, dedicated Sign In, and 3-step progressive Sign Up.
class AuthScreen extends StatefulWidget {
  const AuthScreen({required this.state, super.key});

  final VabcAppState state;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  _AuthView _view = _AuthView.welcome;
  int _signUpStep = 0;
  bool _obscurePassword = true;

  // Sign-Up checkboxes all start unchecked per App Store / privacy compliance
  bool _acceptedLegal = false;
  bool _confirmedAge = false;
  bool _marketingOptIn = false;

  String? _signInError;
  String? _registerError;

  late final AnimationController _welcomeIntroCtrl;

  final _loginIdentifierCtrl = TextEditingController(
    text: 'maria.santos@example.ph',
  );
  final _loginPasswordCtrl = TextEditingController(text: '••••••••');

  final _fullNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _municipalityCtrl = TextEditingController();
  late ClinicBranch _selectedBranch;

  @override
  void initState() {
    super.initState();
    _selectedBranch = widget.state.activeBranches.first;
    _welcomeIntroCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    )..forward();
  }

  @override
  void dispose() {
    _welcomeIntroCtrl.dispose();
    _loginIdentifierCtrl.dispose();
    _loginPasswordCtrl.dispose();
    _fullNameCtrl.dispose();
    _phoneCtrl.dispose();
    _municipalityCtrl.dispose();
    super.dispose();
  }

  void _openSignIn() {
    setState(() {
      _view = _AuthView.signIn;
      _signInError = null;
      _registerError = null;
    });
  }

  void _openSignUp() {
    setState(() {
      _view = _AuthView.signUp;
      _signUpStep = 0;
      _signInError = null;
      _registerError = null;
    });
  }

  void _handleBackNavigation() {
    setState(() {
      _signInError = null;
      _registerError = null;
      if (_view == _AuthView.signUp && _signUpStep > 0) {
        _signUpStep -= 1;
      } else {
        _view = _AuthView.welcome;
      }
    });
  }

  void _handleSignIn() {
    final s = VabcStrings.of(context);
    if (_loginIdentifierCtrl.text.trim().isEmpty ||
        _loginPasswordCtrl.text.isEmpty) {
      setState(() {
        _signInError = s.errSignInRequired;
      });
      return;
    }
    setState(() => _signInError = null);
    widget.state.signInDemo();
  }

  void _handleGoogleSignIn() {
    final s = VabcStrings.of(context);
    final p = VabcColors.of(context);
    setState(() => _signInError = null);
    widget.state.signInDemo();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: p.snackBarBg,
        content: Text(s.signedInGoogleToast),
      ),
    );
  }

  void _handleGoogleSignUp() {
    final s = VabcStrings.of(context);
    final p = VabcColors.of(context);
    setState(() {
      _fullNameCtrl.text = 'Maria Santos';
      _phoneCtrl.text = '+63 917 555 0148';
      _registerError = null;
      _signUpStep = 1;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: p.snackBarBg,
        content: Text(s.googlePrefilledToast),
      ),
    );
  }

  void _advanceSignUpStep() {
    final s = VabcStrings.of(context);
    if (_signUpStep == 0) {
      if (_fullNameCtrl.text.trim().isEmpty || _phoneCtrl.text.trim().isEmpty) {
        setState(() {
          _registerError = s.errSignUpBasicRequired;
        });
        return;
      }
      setState(() {
        _registerError = null;
        _signUpStep = 1;
      });
      return;
    }

    if (_signUpStep == 1) {
      setState(() {
        _registerError = null;
        _signUpStep = 2;
      });
    }
  }

  void _handleRegister() {
    final s = VabcStrings.of(context);
    if (_fullNameCtrl.text.trim().isEmpty || _phoneCtrl.text.trim().isEmpty) {
      setState(() {
        _signUpStep = 0;
        _registerError = s.errSignUpBasicShort;
      });
      return;
    }
    if (!_acceptedLegal) {
      setState(() {
        _registerError = s.errAcceptLegal;
      });
      return;
    }
    if (!_confirmedAge) {
      setState(() {
        _registerError = s.errConfirmAge;
      });
      return;
    }
    setState(() => _registerError = null);
    widget.state.registerPatient(
      fullName: _fullNameCtrl.text,
      phone: _phoneCtrl.text,
      municipality: _municipalityCtrl.text,
      homeBranch: _selectedBranch,
      marketingOptIn: _marketingOptIn,
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduce = VabcMotion.reduceMotion(context);
    final p = VabcColors.of(context);

    return PopScope(
      canPop: _view == _AuthView.welcome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _view != _AuthView.welcome) {
          _handleBackNavigation();
        }
      },
      child: Scaffold(
        backgroundColor: p.canvas,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: AnimatedSwitcher(
                duration: reduce ? Duration.zero : VabcMotion.standard,
                switchInCurve: VabcMotion.easeOut,
                child: switch (_view) {
                  _AuthView.welcome => KeyedSubtree(
                      key: const ValueKey<_AuthView>(_AuthView.welcome),
                      child: _buildWelcomeView(context),
                    ),
                  _AuthView.signIn => KeyedSubtree(
                      key: const ValueKey<_AuthView>(_AuthView.signIn),
                      child: _buildSignInView(context),
                    ),
                  _AuthView.signUp => KeyedSubtree(
                      key: const ValueKey<_AuthView>(_AuthView.signUp),
                      child: _buildSignUpView(context, reduce),
                    ),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeView(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final estimates = widget.state.branchesByDistance;
    final nearest = estimates.isNotEmpty ? estimates.first : null;
    final openCount = widget.state.activeBranches.length;
    final topSurface =
        Color.lerp(p.surface, p.canvas, p.isDark ? 0.52 : 0.28) ?? p.surface;
    final bottomSurface =
        Color.lerp(p.canvas, p.surfaceSubtle, p.isDark ? 0.35 : 0.40) ??
        p.surfaceSubtle;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[topSurface, p.canvas, bottomSurface],
          stops: const <double>[0.0, 0.48, 1.0],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final minHeight =
              (constraints.maxHeight - 34).clamp(0.0, double.infinity);

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // Top-right discreet Preview trigger
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: <Widget>[
                      Tooltip(
                        message: s.previewTooltip,
                        child: TactileButton(
                          child: OutlinedButton.icon(
                            onPressed: widget.state.signInDemo,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(44, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 6,
                              ),
                              backgroundColor: p.surface.withValues(alpha: 0.92),
                              foregroundColor: p.textSecondary,
                              side: BorderSide(
                                color: p.border.withValues(alpha: 0.85),
                                width: 0.8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(CupertinoIcons.eye, size: 15),
                            label: Text(
                              s.preview,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Clean centered transparent emblem floating over open breathing room
                  _StaggerReveal(
                    animation: _welcomeIntroCtrl,
                    begin: 0.0,
                    end: 0.65,
                    initialScale: 0.94,
                    slideY: 8,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Center(
                        child: VictorioLogo(size: 204, elevated: true),
                      ),
                    ),
                  ),

                  // Cohesive elevated bottom action dock (Urgent Care + Sign Up / Sign In)
                  _StaggerReveal(
                    animation: _welcomeIntroCtrl,
                    begin: 0.20,
                    end: 0.90,
                    initialScale: 0.97,
                    slideY: 14,
                    child: _WelcomeActionDock(
                      openCount: openCount,
                      nearestLabel: nearest != null
                          ? '${nearest.branch.name} · ${nearest.distanceKm.toStringAsFixed(1)} km'
                          : s.bulacanBranches,
                      onNearMe: () => openVictorioNearMe(
                        context,
                        widget.state,
                        allowBooking: false,
                      ),
                      onFirstAid: () => showFirstAidGuideSheet(context),
                      onSignUp: _openSignUp,
                      onSignIn: _openSignIn,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSignInView(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      children: <Widget>[
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: <Widget>[
            TextButton.icon(
              onPressed: _handleBackNavigation,
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: p.heading,
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              icon: const Icon(CupertinoIcons.chevron_back, size: 18),
              label: Text(s.back),
            ),
            Tooltip(
              message: s.previewTooltip,
              child: TextButton.icon(
                onPressed: widget.state.signInDemo,
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  foregroundColor: p.textSecondary,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Icon(CupertinoIcons.eye, size: 15),
                label: Text(s.preview),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            const VictorioLogo(size: 56, showTextRing: false),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                s.signIn,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        VabcCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                controller: _loginIdentifierCtrl,
                textInputAction: TextInputAction.next,
                onChanged: (_) {
                  if (_signInError != null) {
                    setState(() => _signInError = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: s.emailPhonePatientId,
                  prefixIcon: const Icon(CupertinoIcons.person),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _loginPasswordCtrl,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                onChanged: (_) {
                  if (_signInError != null) {
                    setState(() => _signInError = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: s.password,
                  prefixIcon: const Icon(CupertinoIcons.lock),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword ? s.showPassword : s.hidePassword,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: () => setState(
                      () => _obscurePassword = !_obscurePassword,
                    ),
                    icon: Icon(
                      _obscurePassword
                          ? CupertinoIcons.eye
                          : CupertinoIcons.eye_slash,
                    ),
                  ),
                ),
              ),
              if (_signInError != null) ...<Widget>[
                const SizedBox(height: 10),
                _ValidationBanner(message: _signInError ?? ''),
              ],
              const SizedBox(height: 14),
              TactileButton(
                heavyHaptic: true,
                child: ElevatedButton(
                  onPressed: _handleSignIn,
                  child: Text(s.signIn),
                ),
              ),
              const SizedBox(height: 14),
              _OrDivider(label: s.or),
              const SizedBox(height: 14),
              _GoogleDemoButton(
                label: s.continueWithGoogle,
                onPressed: _handleGoogleSignIn,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              s.newToVictorio,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            TextButton(
              onPressed: _openSignUp,
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: p.ceruleanText,
              ),
              child: Text(s.signUp),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSignUpView(BuildContext context, bool reduce) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final activeBranches = widget.state.activeBranches;
    final stepTitle = switch (_signUpStep) {
      0 => s.stepBasicDetails,
      1 => s.stepClinicLocation,
      _ => s.stepConsentFinish,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      children: <Widget>[
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: <Widget>[
            TextButton.icon(
              onPressed: _handleBackNavigation,
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: p.heading,
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              icon: const Icon(CupertinoIcons.chevron_back, size: 18),
              label: Text(_signUpStep > 0 ? s.previous : s.back),
            ),
            Text(
              s.stepOfThree(_signUpStep + 1),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontFeatures: VabcTheme.tabular,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          s.createAccount,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 2),
        Text(
          stepTitle,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        _SignUpProgressBar(
          currentStep: _signUpStep,
          reduce: reduce,
        ),
        const SizedBox(height: 14),
        VabcCard(
          child: VabcAnimatedSize(
            child: AnimatedSwitcher(
              duration: reduce ? Duration.zero : VabcMotion.quick,
              switchInCurve: VabcMotion.easeOut,
              child: switch (_signUpStep) {
                0 => _buildSignUpStep0(context),
                1 => _buildSignUpStep1(context, activeBranches),
                _ => _buildSignUpStep2(context),
              },
            ),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              s.alreadyHaveAccount,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            TextButton(
              onPressed: _openSignIn,
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: p.ceruleanText,
              ),
              child: Text(s.signIn),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSignUpStep0(BuildContext context) {
    final s = VabcStrings.of(context);
    return Column(
      key: const ValueKey<int>(0),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _GoogleDemoButton(
          label: s.signUpWithGoogle,
          onPressed: _handleGoogleSignUp,
        ),
        const SizedBox(height: 14),
        _OrDivider(label: s.orSignUpManually),
        const SizedBox(height: 14),
        TextField(
          controller: _fullNameCtrl,
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            if (_registerError != null) setState(() => _registerError = null);
          },
          decoration: InputDecoration(
            labelText: s.fullName,
            hintText: s.fullNameHint,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          onChanged: (_) {
            if (_registerError != null) setState(() => _registerError = null);
          },
          decoration: InputDecoration(
            labelText: s.mobileNumber,
            hintText: s.mobileNumberHint,
          ),
        ),
        if (_registerError != null) ...<Widget>[
          const SizedBox(height: 10),
          _ValidationBanner(message: _registerError ?? ''),
        ],
        const SizedBox(height: 14),
        TactileButton(
          child: ElevatedButton(
            onPressed: _advanceSignUpStep,
            child: Text(s.continueLabel),
          ),
        ),
      ],
    );
  }

  Widget _buildSignUpStep1(
    BuildContext context,
    List<ClinicBranch> activeBranches,
  ) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    return Column(
      key: const ValueKey<int>(1),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          controller: _municipalityCtrl,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: s.barangayMunicipality,
            hintText: s.barangayHint,
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<ClinicBranch>(
          initialValue: _selectedBranch,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: s.preferredHomeBranch,
          ),
          items: activeBranches
              .map(
                (b) => DropdownMenuItem<ClinicBranch>(
                  value: b,
                  child: Text(
                    '${b.code} · ${b.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(growable: false),
          onChanged: (value) {
            if (value != null) {
              setState(() => _selectedBranch = value);
            }
          },
        ),
        const SizedBox(height: 12),
        AccentInfoStrip(
          accentColor: VabcColors.cerulean,
          backgroundColor: p.ceruleanSoft,
          child: Text(
            s.qrWorksAllBranches,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: p.heading,
            ),
          ),
        ),
        const SizedBox(height: 14),
        TactileButton(
          child: ElevatedButton(
            onPressed: _advanceSignUpStep,
            child: Text(s.continueLabel),
          ),
        ),
      ],
    );
  }

  Widget _buildSignUpStep2(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final namePreview = _fullNameCtrl.text.trim().isEmpty
        ? s.newPatient
        : _fullNameCtrl.text.trim();
    final phonePreview = _phoneCtrl.text.trim();

    return Column(
      key: const ValueKey<int>(2),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AccentInfoStrip(
          accentColor: p.mintText,
          backgroundColor: p.mintSoft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                namePreview,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: p.heading,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$phonePreview · ${s.homePrefix}: ${_selectedBranch.code} · ${_selectedBranch.name}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: p.mintText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _AccessibleCheckboxRow(
          value: _acceptedLegal,
          onChanged: (v) => setState(() {
            _acceptedLegal = v;
            _registerError = null;
          }),
          label: s.agreeLegalLabel,
        ),
        Padding(
          padding: const EdgeInsets.only(left: 40),
          child: Wrap(
            spacing: 4,
            children: <Widget>[
              TextButton(
                onPressed: () => showTermsOfServiceSheet(context),
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  foregroundColor: p.ceruleanText,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(
                  s.termsOfService,
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
              TextButton(
                onPressed: () => showPrivacyPolicySheet(context),
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  foregroundColor: p.ceruleanText,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(
                  s.privacyPolicyLabel,
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
            ],
          ),
        ),
        _AccessibleCheckboxRow(
          value: _confirmedAge,
          onChanged: (v) => setState(() {
            _confirmedAge = v;
            _registerError = null;
          }),
          label: s.confirmAgeLabel,
        ),
        _AccessibleCheckboxRow(
          value: _marketingOptIn,
          onChanged: (v) => setState(() => _marketingOptIn = v),
          label: s.optionalMarketingLabel,
        ),
        if (_registerError != null) ...<Widget>[
          const SizedBox(height: 8),
          _ValidationBanner(message: _registerError ?? ''),
        ],
        const SizedBox(height: 12),
        TactileButton(
          heavyHaptic: true,
          child: ElevatedButton(
            onPressed: _handleRegister,
            child: Text(s.createAccountGenerateQr),
          ),
        ),
      ],
    );
  }
}

class _StaggerReveal extends StatelessWidget {
  const _StaggerReveal({
    required this.animation,
    required this.begin,
    required this.end,
    required this.initialScale,
    required this.slideY,
    required this.child,
  });

  final Animation<double> animation;
  final double begin;
  final double end;
  final double initialScale;
  final double slideY;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (VabcMotion.reduceMotion(context)) {
      return child;
    }

    final curved = CurvedAnimation(
      parent: animation,
      curve: Interval(begin, end, curve: VabcMotion.easeOut),
    );

    return AnimatedBuilder(
      animation: curved,
      child: child,
      builder: (context, builtChild) {
        final t = curved.value;
        final scale = initialScale + ((1.0 - initialScale) * t);
        final dy = slideY * (1.0 - t);
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, dy),
            child: Transform.scale(
              scale: scale,
              child: builtChild,
            ),
          ),
        );
      },
    );
  }
}

class _WelcomeActionDock extends StatelessWidget {
  const _WelcomeActionDock({
    required this.openCount,
    required this.nearestLabel,
    required this.onNearMe,
    required this.onFirstAid,
    required this.onSignUp,
    required this.onSignIn,
  });

  final int openCount;
  final String nearestLabel;
  final VoidCallback onNearMe;
  final VoidCallback onFirstAid;
  final VoidCallback onSignUp;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final stackVertically = MediaQuery.textScalerOf(context).scale(14) > 20;

    return VabcCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: VabcColors.mint.withValues(alpha: 0.35),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: p.mintText,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      s.needUrgentCare,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              InlineStatusLabel(
                label: s.openCountLabel(openCount),
                color: p.mintText,
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            s.urgentNoAccountSubtitle,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          if (stackVertically)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _UrgentDockTile(
                  title: s.victorioNearMe,
                  subtitle: nearestLabel,
                  icon: CupertinoIcons.location_fill,
                  surfaceColor: p.ceruleanSoft,
                  borderColor: VabcColors.cerulean.withValues(alpha: 0.32),
                  iconBoxColor: VabcColors.cerulean,
                  iconColor: Colors.white,
                  onTap: onNearMe,
                ),
                const SizedBox(height: 10),
                _UrgentDockTile(
                  title: s.firstAidGuest,
                  subtitle: s.firstAidQuickSubtitle,
                  icon: Icons.health_and_safety_rounded,
                  surfaceColor: p.mintSoft,
                  borderColor: VabcColors.mint.withValues(alpha: 0.55),
                  iconBoxColor: VabcColors.mint,
                  iconColor: VabcColors.navyDark,
                  onTap: onFirstAid,
                ),
              ],
            )
          else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    child: _UrgentDockTile(
                      title: s.victorioNearMe,
                      subtitle: nearestLabel,
                      icon: CupertinoIcons.location_fill,
                      surfaceColor: p.ceruleanSoft,
                      borderColor: VabcColors.cerulean.withValues(alpha: 0.32),
                      iconBoxColor: VabcColors.cerulean,
                      iconColor: Colors.white,
                      onTap: onNearMe,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _UrgentDockTile(
                      title: s.firstAidGuest,
                      subtitle: s.firstAidQuickSubtitle,
                      icon: Icons.health_and_safety_rounded,
                      surfaceColor: p.mintSoft,
                      borderColor: VabcColors.mint.withValues(alpha: 0.55),
                      iconBoxColor: VabcColors.mint,
                      iconColor: VabcColors.navyDark,
                      onTap: onFirstAid,
                    ),
                  ),
                ],
              ),
            ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(),
          ),
          TactileButton(
            heavyHaptic: true,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: VabcColors.cerulean.withValues(alpha: 0.24),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: onSignUp,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 52),
                ),
                child: Text(s.signUp),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TactileButton(
            child: OutlinedButton(
              onPressed: onSignIn,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 50),
                backgroundColor: p.isDark ? p.surfaceElevated : p.canvas,
                foregroundColor: p.heading,
                side: BorderSide(
                  color: p.border.withValues(alpha: 0.9),
                ),
              ),
              child: Text(s.signIn),
            ),
          ),
        ],
      ),
    );
  }
}

class _UrgentDockTile extends StatelessWidget {
  const _UrgentDockTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.surfaceColor,
    required this.borderColor,
    required this.iconBoxColor,
    required this.iconColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color surfaceColor;
  final Color borderColor;
  final Color iconBoxColor;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);

    return TactilePress(
      onTap: onTap,
      pressScale: 0.96,
      semanticButton: true,
      semanticLabel: '$title, $subtitle',
      child: Container(
        constraints: const BoxConstraints(minHeight: 88),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: 0.9),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: iconBoxColor,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 18, color: iconColor),
                ),
                Icon(
                  CupertinoIcons.chevron_forward,
                  size: 14,
                  color: p.textSecondary,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 13.5,
                        color: p.heading,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontFeatures: VabcTheme.tabular,
                        color: p.textSecondary,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SignUpProgressBar extends StatelessWidget {
  const _SignUpProgressBar({
    required this.currentStep,
    required this.reduce,
  });

  final int currentStep;
  final bool reduce;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final factor = ((currentStep + 1) / 3).clamp(0.0, 1.0);
    final labels = <String>[
      s.progressInfo,
      s.progressBranch,
      s.progressConsent,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Container(
            height: 6,
            color: p.surfaceSubtle,
            alignment: Alignment.centerLeft,
            child: AnimatedFractionallySizedBox(
              duration: reduce ? Duration.zero : VabcMotion.standard,
              curve: VabcMotion.easeOut,
              widthFactor: factor,
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  color: VabcColors.cerulean,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: labels.asMap().entries.map((entry) {
            final idx = entry.key;
            final active = idx <= currentStep;
            final align = idx == 0
                ? TextAlign.left
                : idx == 2
                    ? TextAlign.right
                    : TextAlign.center;
            return Expanded(
              child: Text(
                entry.value,
                textAlign: align,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontFeatures: VabcTheme.tabular,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? p.ceruleanText : p.textMuted,
                ),
              ),
            );
          }).toList(growable: false),
        ),
      ],
    );
  }
}

class _GoogleDemoButton extends StatelessWidget {
  const _GoogleDemoButton({
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);

    return TactileButton(
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: p.surface,
          foregroundColor: p.heading,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: p.navySoft,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: p.border.withValues(alpha: 0.9),
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                'G',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.0,
                  fontWeight: FontWeight.w800,
                  color: p.navyText,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        const Expanded(child: Divider()),
        Flexible(
          flex: 4,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
        const Expanded(child: Divider()),
      ],
    );
  }
}

class _AccessibleCheckboxRow extends StatelessWidget {
  const _AccessibleCheckboxRow({
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            SizedBox(
              width: 44,
              height: 44,
              child: Checkbox(
                value: value,
                activeColor: VabcColors.cerulean,
                onChanged: (v) => onChanged(v ?? false),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ValidationBanner extends StatelessWidget {
  const _ValidationBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return Semantics(
      liveRegion: true,
      child: AccentInfoStrip(
        accentColor: p.cat3Fg,
        backgroundColor: p.cat3Bg,
        child: Row(
          children: <Widget>[
            Icon(
              Icons.error_outline_rounded,
              size: 18,
              color: p.cat3Fg,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: p.cat3Fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
