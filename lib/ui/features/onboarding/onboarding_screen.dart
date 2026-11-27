import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/brand.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../shell/shell_screen.dart';

/// Écran de bienvenue : noir, la promesse, le chrome liquide et un bouton.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  static const _chrome = 'assets/art/chrome.png';

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF161617),
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Reflet flou qui entre par le coin supérieur droit.
            Positioned(
              top: -size.height * 0.07,
              right: -size.width * 0.55,
              width: size.width * 1.15,
              child: ExcludeSemantics(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: Transform.rotate(angle: 0.5, child: Image.asset(_chrome)),
                ),
              ),
            ),
            // La sculpture de chrome, débordant des deux côtés, flotte doucement.
            Positioned(
              left: -size.width * 0.2,
              right: -size.width * 0.2,
              bottom: size.height * 0.07,
              child: ExcludeSemantics(
                child: Reveal(
                  delay: 200,
                  offset: 140,
                  child: Looping(
                    period: const Duration(seconds: 8),
                    builder: (context, t) => AnimatedBuilder(
                      animation: t,
                      child: Image.asset(_chrome, filterQuality: FilterQuality.medium),
                      builder: (context, child) {
                        final a = t.value * math.pi * 2;
                        return Transform.translate(
                          offset: Offset(0, math.sin(a) * 8),
                          child: Transform.rotate(angle: 0.06 + math.sin(a) * 0.025, child: child),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.only(top: size.height * 0.19),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Reveal(child: BrandName(color: Colors.white)),
                            const SizedBox(height: 22),
                            Reveal(
                              delay: 120,
                              child: Text.rich(
                                TextSpan(
                                  text: 'Vos finances deviennent\ncosmiquement ',
                                  children: [
                                    TextSpan(
                                      text: 'simples',
                                      style: AzTheme.display(
                                        33,
                                        color: AzColors.accent,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    const TextSpan(text: ' !'),
                                  ],
                                ),
                                style: AzTheme.display(
                                  33,
                                  color: Colors.white,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Reveal(
                      delay: 420,
                      child: ArrowButton(
                        label: 'Commencer',
                        background: Colors.white,
                        foreground: AzColors.ink,
                        onTap: () => Navigator.of(context).pushReplacement(
                          MaterialPageRoute<void>(builder: (_) => const ShellScreen()),
                        ),
                      ),
                    ),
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
