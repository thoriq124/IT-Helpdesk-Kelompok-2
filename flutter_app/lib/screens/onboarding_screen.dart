import 'package:flutter/material.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onComplete;
  const OnboardingScreen({super.key, required this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingSlide {
  final String line1;
  final String line2;
  final String desc1;
  final String desc2;
  final String cta;
  final String imageAsset;
  final List<double> maskStops;
  final List<Color> maskColors;

  const _OnboardingSlide({
    required this.line1,
    required this.line2,
    required this.desc1,
    required this.desc2,
    required this.cta,
    required this.imageAsset,
    required this.maskStops,
    required this.maskColors,
  });
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _index = 0;

  static const _slides = [
    _OnboardingSlide(
      line1: 'Report',
      line2: 'IT Issues',
      desc1: 'Easily report device and',
      desc2: 'network problems.',
      cta: 'Next',
      imageAsset: 'assets/images/onb1-laptop.png',
      maskStops: [0.0, 0.14, 0.81, 0.91, 1.0],
      maskColors: [
        Colors.transparent,
        Colors.black,
        Colors.black,
        Color(0xCC000000),
        Colors.transparent,
      ],
    ),
    _OnboardingSlide(
      line1: 'Track',
      line2: 'Every Step',
      desc1: 'Follow your ticket until',
      desc2: 'the issue is resolved.',
      cta: 'Next',
      imageAsset: 'assets/images/onb2-teknisi.png',
      maskStops: [0.0, 0.27, 0.81, 0.91, 1.0],
      maskColors: [
        Colors.black,
        Colors.black,
        Colors.black,
        Color(0xCC000000),
        Colors.transparent,
      ],
    ),
    _OnboardingSlide(
      line1: 'Connected in',
      line2: 'One System',
      desc1: 'Employees, admins, and',
      desc2: 'technicians work together.',
      cta: 'Get Started',
      imageAsset: 'assets/images/onb3-tim.png',
      maskStops: [0.0, 0.20, 0.81, 0.91, 1.0],
      maskColors: [
        Colors.transparent,
        Colors.black,
        Colors.black,
        Color(0xCC000000),
        Colors.transparent,
      ],
    ),
  ];

  void _next() {
    if (_index < _slides.length - 1) {
      setState(() => _index++);
    } else {
      widget.onComplete();
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_index];
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.19, 0.34, 0.53, 0.78, 0.85, 1.0],
            colors: [
              Color(0xFF06378C),
              Color(0xFF06378C),
              Color(0xFF0866E8),
              Color(0xFF58C5FF),
              Color(0xFFACDBF9),
              Color(0xFFD3ECFD),
              Color(0xFFFFFFFF),
            ],
          ),
        ),
        child: Stack(
          children: [
            // Masked original Figma photo
            Positioned(
              left: 0,
              right: 0,
              top: size.height * (_index == 1 ? 0.25 : 0.31),
              height: size.height * (_index == 1 ? 0.58 : 0.52),
              child: ShaderMask(
                shaderCallback: (rect) => LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: slide.maskStops,
                  colors: slide.maskColors,
                ).createShader(rect),
                blendMode: BlendMode.dstIn,
                child: Image.asset(
                  slide.imageAsset,
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              ),
            ),

            // Content
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 22, top: 10),
                      child: GestureDetector(
                        onTap: widget.onComplete,
                        child: Container(
                          height: 35,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          decoration: BoxDecoration(
                            color: const Color(0xBFACDCFF),
                            borderRadius: BorderRadius.circular(100),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'Skip',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0B2262),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(32, 10, 32, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          slide.line1,
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w700,
                            height: 1.18,
                            letterSpacing: -0.7,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          slide.line2,
                          style: const TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w700,
                            height: 1.18,
                            letterSpacing: -0.7,
                            color: Color(0xFFA9F4FF),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '${slide.desc1}\n${slide.desc2}',
                          style: const TextStyle(
                            fontSize: 16.5,
                            height: 1.35,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: 36,
                          height: 7,
                          decoration: BoxDecoration(
                            color: const Color(0xFF16E8FF),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(27, 0, 27, 22),
                    child: Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: OutlinedButton(
                            onPressed: _next,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              side: const BorderSide(color: Color(0xFF91D2FF)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(100),
                              ),
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Center(
                                  child: Text(
                                    slide.cta,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0B2262),
                                    ),
                                  ),
                                ),
                                const Positioned(
                                  right: 6,
                                  child: Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Color(0xFF0866E8),
                                    size: 22,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Already have an account? ',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFF0B2262),
                              ),
                            ),
                            GestureDetector(
                              onTap: widget.onComplete,
                              child: const Text(
                                'Log in',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF0659D9),
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_slides.length, (i) {
                            final active = i == _index;
                            return GestureDetector(
                              onTap: () => setState(() => _index = i),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                height: 9,
                                width: active ? 28 : 9,
                                decoration: BoxDecoration(
                                  color: active
                                      ? const Color(0xFF0866E8)
                                      : const Color(0xCC91D2FF),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
