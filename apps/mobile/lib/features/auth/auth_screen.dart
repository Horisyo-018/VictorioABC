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
  const AuthScreen({
    required this.state,
    this.playOpeningMorph = false,
    super.key,
  });

  final VabcAppState state;
  final bool playOpeningMorph;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  _AuthView _view = _AuthView.welcome;
  int _signUpStep = 0;
  bool _obscurePassword = true;
  bool _obscureSignUpPassword = true;
  bool _introStarted = false;

  // Sign-Up checkboxes all start unchecked per App Store / privacy compliance
  bool _acceptedLegal = false;
  bool _confirmedAge = false;
  bool _marketingOptIn = false;

  String? _signInError;
  String? _registerError;

  late final AnimationController _welcomeIntroCtrl;

  final _loginIdentifierCtrl = TextEditingController();
  final _loginPasswordCtrl = TextEditingController();

  final _fullNameCtrl = TextEditingController();
  final _signUpEmailCtrl = TextEditingController();
  final _signUpPasswordCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _municipalityCtrl = TextEditingController();
  late ClinicBranch _selectedBranch;

  @override
  void initState() {
    super.initState();
    _selectedBranch = widget.state.activeBranches.first;
    _welcomeIntroCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_introStarted) return;
    _introStarted = true;
    final reduce = VabcMotion.reduceMotion(context);
    if (!widget.playOpeningMorph || reduce) {
      _welcomeIntroCtrl.value = 1.0;
    } else {
      _welcomeIntroCtrl.forward();
    }
  }

  @override
  void dispose() {
    _welcomeIntroCtrl.dispose();
    _loginIdentifierCtrl.dispose();
    _loginPasswordCtrl.dispose();
    _fullNameCtrl.dispose();
    _signUpEmailCtrl.dispose();
    _signUpPasswordCtrl.dispose();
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

  Future<void> _handleSignIn() async {
    final s = VabcStrings.of(context);
    if (_loginIdentifierCtrl.text.trim().isEmpty ||
        _loginPasswordCtrl.text.isEmpty) {
      setState(() {
        _signInError = s.errSignInRequired;
      });
      return;
    }
    setState(() => _signInError = null);
    final err = await widget.state.signInWithEmail(
      email: _loginIdentifierCtrl.text,
      password: _loginPasswordCtrl.text,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() => _signInError = err);
    }
  }

  void _advanceSignUpStep() {
    final s = VabcStrings.of(context);
    if (_signUpStep == 0) {
      final email = _signUpEmailCtrl.text.trim();
      final pwd = _signUpPasswordCtrl.text;
      if (_fullNameCtrl.text.trim().isEmpty ||
          _phoneCtrl.text.trim().isEmpty ||
          !email.contains('@')) {
        setState(() {
          _registerError = s.errSignUpBasicRequired;
        });
        return;
      }
      if (pwd.length < 6) {
        setState(() {
          _registerError = s.errPasswordShort;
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

  Future<void> _handleRegister() async {
    final s = VabcStrings.of(context);
    if (_fullNameCtrl.text.trim().isEmpty ||
        _phoneCtrl.text.trim().isEmpty ||
        !_signUpEmailCtrl.text.trim().contains('@') ||
        _signUpPasswordCtrl.text.length < 6) {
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
    final err = await widget.state.signUpWithEmail(
      email: _signUpEmailCtrl.text,
      password: _signUpPasswordCtrl.text,
      fullName: _fullNameCtrl.text,
      phone: _phoneCtrl.text,
      municipality: _municipalityCtrl.text,
      homeBranch: _selectedBranch,
      marketingOptIn: _marketingOptIn,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() => _registerError = err);
    }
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
    final reduce = VabcMotion.reduceMotion(context);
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

    final emergeAnim = CurvedAnimation(
      parent: _welcomeIntroCtrl,
      curve: const Interval(0.0, 0.42, curve: VabcMotion.easeOut),
    );
    final glideAnim = CurvedAnimation(
      parent: _welcomeIntroCtrl,
      curve: const Interval(0.42, 1.0, curve: VabcMotion.iosSheet),
    );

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
          final centerDrop =
              (constraints.maxHeight * 0.17).clamp(28.0, 140.0);

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: AnimatedBuilder(
                animation: _welcomeIntroCtrl,
                builder: (context, _) {
                  final emergeT = reduce ? 1.0 : emergeAnim.value.clamp(0.0, 1.0);
                  final glideT = reduce ? 1.0 : glideAnim.value.clamp(0.0, 1.0);
                  final logoScale = 0.88 + (0.12 * emergeT);
                  final logoDy = centerDrop * (1.0 - glideT);
                  final dockDy = 32.0 * (1.0 - glideT);

                  return Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      // Top-right discreet Preview trigger fades in as logo glides up
                      Opacity(
                        opacity: glideT,
                        child: Row(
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
                                    backgroundColor:
                                        p.surface.withValues(alpha: 0.92),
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
                      ),

                      // Centered transparent emblem emerges over soft radial aura, then glides up
                      Transform.translate(
                        offset: Offset(0, logoDy),
                        child: Opacity(
                          opacity: emergeT,
                          child: Transform.scale(
                            scale: logoScale,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              child: Center(
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: <Widget>[
                                    Container(
                                      width: 248,
                                      height: 248,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: RadialGradient(
                                          colors: <Color>[
                                            VabcColors.cerulean.withValues(
                                              alpha: p.isDark ? 0.22 : 0.16,
                                            ),
                                            VabcColors.mint.withValues(
                                              alpha: p.isDark ? 0.12 : 0.10,
                                            ),
                                            Colors.transparent,
                                          ],
                                          stops: const <double>[0.0, 0.55, 1.0],
                                        ),
                                      ),
                                    ),
                                    const VictorioLogo(
                                      size: 204,
                                      elevated: true,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Cohesive elevated bottom action dock rises underneath
                      Opacity(
                        opacity: glideT,
                        child: Transform.translate(
                          offset: Offset(0, dockDy),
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
                      ),
                    ],
                  );
                },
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
    final openCount = widget.state.activeBranches.length;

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
              child: VabcSoftActionButton(
                label: s.preview,
                icon: CupertinoIcons.eye,
                tone: VabcActionTone.neutral,
                onTap: widget.state.signInDemo,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Atmospheric cerulean-to-mint clinical header
        Container(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: p.isDark
                  ? <Color>[
                      VabcColors.cerulean.withValues(alpha: 0.24),
                      VabcColors.mint.withValues(alpha: 0.14),
                    ]
                  : <Color>[
                      p.ceruleanSoft,
                      p.mintSoft,
                    ],
            ),
            border: Border.all(
              color: VabcColors.cerulean.withValues(alpha: p.isDark ? 0.35 : 0.22),
              width: 0.9,
            ),
          ),
          child: Column(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.surface.withValues(alpha: p.isDark ? 0.85 : 0.94),
                  border: Border.all(
                    color: VabcColors.cerulean.withValues(alpha: 0.28),
                    width: 1.5,
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: VabcColors.cerulean.withValues(alpha: 0.22),
                      blurRadius: 20,
                      spreadRadius: 2,
                    ),
                    BoxShadow(
                      color: VabcColors.mint.withValues(alpha: 0.18),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: const VictorioLogo(size: 72, showTextRing: false),
              ),
              const SizedBox(height: 12),
              Text(
                s.signIn,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: p.surface.withValues(alpha: p.isDark ? 0.72 : 0.88),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: p.border.withValues(alpha: 0.75),
                    width: 0.75,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: p.mintText,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        '${s.openCountLabel(openCount)} · ${s.bulacanBranches}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          fontFeatures: VabcTheme.tabular,
                          color: p.heading,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Segmented mode switcher (Sign In | Sign Up)
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: p.surfaceSubtle,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: p.border.withValues(alpha: 0.7),
              width: 0.75,
            ),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 40),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: VabcColors.navyDark.withValues(
                          alpha: p.isDark ? 0.3 : 0.08,
                        ),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    s.signIn,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: p.heading,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: TactilePress(
                  onTap: _openSignUp,
                  pressScale: 0.96,
                  semanticButton: true,
                  semanticLabel: s.signUp,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 40),
                    alignment: Alignment.center,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      s.signUp,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: p.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Elevated VabcCard form with cerulean-tinted shadow
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: VabcColors.cerulean.withValues(
                  alpha: p.isDark ? 0.16 : 0.11,
                ),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: VabcCard(
            borderRadius: 18,
            padding: const EdgeInsets.all(18),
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
                    hintText: 'name@example.ph',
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
                    hintText: '••••••••',
                    prefixIcon: const Icon(CupertinoIcons.lock),
                    suffixIcon: IconButton(
                      tooltip:
                          _obscurePassword ? s.showPassword : s.hidePassword,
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
                const SizedBox(height: 16),
                TactileButton(
                  heavyHaptic: true,
                  child: ElevatedButton(
                    onPressed: widget.state.isAuthBusy ? null : _handleSignIn,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 52),
                    ),
                    child: widget.state.isAuthBusy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : Text(s.signIn),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Calm trust footer
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                CupertinoIcons.shield_lefthalf_fill,
                size: 16,
                color: p.ceruleanText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.qrWorksAllBranches,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: p.textSecondary,
                        height: 1.35,
                      ),
                ),
              ),
            ],
          ),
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
          controller: _signUpEmailCtrl,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            if (_registerError != null) setState(() => _registerError = null);
          },
          decoration: InputDecoration(
            labelText: s.emailLabel,
            hintText: 'maria.santos@example.ph',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _signUpPasswordCtrl,
          obscureText: _obscureSignUpPassword,
          textInputAction: TextInputAction.next,
          onChanged: (_) {
            if (_registerError != null) setState(() => _registerError = null);
          },
          decoration: InputDecoration(
            labelText: s.passwordLabel,
            suffixIcon: IconButton(
              tooltip: _obscureSignUpPassword ? s.showPassword : s.hidePassword,
              constraints: const BoxConstraints(
                minWidth: 48,
                minHeight: 48,
              ),
              onPressed: () => setState(
                () => _obscureSignUpPassword = !_obscureSignUpPassword,
              ),
              icon: Icon(
                _obscureSignUpPassword
                    ? CupertinoIcons.eye
                    : CupertinoIcons.eye_slash,
              ),
            ),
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
                    '${b.code} · ${b.displayName}',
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
