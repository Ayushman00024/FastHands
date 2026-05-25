import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'browse.dart';
import 'sellitem.dart';
import 'topbar.dart';
import 'profile_screen.dart';

const _kAmber   = Color(0xFFF5A623);
const _kDark    = Color(0xFF0A0A0A);
const _kBg      = Color(0xFFF7F4EF);
const _kAmberBg = Color(0xFFFFF0D6);
const _kBlueBg  = Color(0xFFE6F0FB);
const _kBlue    = Color(0xFF185FA5);
const _kGreenBg = Color(0xFFE6F5EE);
const _kGreen   = Color(0xFF0F6E56);

const _kAmberIconBg = Color(0x1EF5A623);
const _kGreenIconBg = Color(0x1E4CAF7D);
const _kBlueIconBg  = Color(0x1E5B8DEF);
const _kOrangeIconBg= Color(0x1EFF9800);

double _scale(double width, double base) {
  if (width < 360) return base * 0.85;
  if (width < 600) return base;
  if (width < 900) return base * 1.2;
  return base * 1.4;
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    with SingleTickerProviderStateMixin {
  int currentIndex = 0;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  // FIX: Track which tabs have been visited so IndexedStack only builds them once
  final Set<int> _visitedTabs = {0};

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200), // FIX: shortened — IndexedStack makes slide pointless
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );
    // FIX: Removed _slideAnim — no slide on tab switch, only first-load fade
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _onTabChange(int index) {
    if (currentIndex == index) return;
    setState(() {
      currentIndex = index;
      _visitedTabs.add(index); // FIX: mark tab as visited so it gets built
    });
    // FIX: No animation replay on tab switch — IndexedStack shows instantly
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TopBar(
        currentIndex: currentIndex,
        onTap: _onTabChange,
      ),
      body: SafeArea(
        // FIX: FadeTransition only on first load; tab switching is instant via IndexedStack
        child: RepaintBoundary(
          child: FadeTransition(
            opacity: _fadeAnim,
            // FIX: IndexedStack keeps all screens alive — zero rebuild cost on tab switch
            child: IndexedStack(
              index: currentIndex,
              children: [
                _HomeContent(onTabChange: _onTabChange),
                // FIX: Lazy-build other tabs only after first visit — avoids upfront cost
                _visitedTabs.contains(1) ? const BrowseScreen()    : const SizedBox.shrink(),
                _visitedTabs.contains(2) ? const SellItemScreen()  : const SizedBox.shrink(),
                _visitedTabs.contains(3) ? const ProfileScreen()   : const SizedBox.shrink(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  final ValueChanged<int> onTabChange;
  const _HomeContent({required this.onTabChange});

  @override
  Widget build(BuildContext context) {
    final mq          = MediaQuery.of(context);
    final screenWidth  = mq.size.width;
    final topPadding   = mq.padding.top;

    return SingleChildScrollView(
      key: const ValueKey('home'),
      child: Column(
        children: [
          _HeroSection(
            screenWidth: screenWidth,
            topPadding: topPadding,
            onTabChange: onTabChange,
          ),
          const _StatsBar(),
          _HowItWorksSection(screenWidth: screenWidth),
          _TrustSection(screenWidth: screenWidth),
          _CTASection(screenWidth: screenWidth, onTabChange: onTabChange),
        ],
      ),
    );
  }
}

// ── HERO ──────────────────────────────────────────────────────────────────────
class _HeroSection extends StatelessWidget {
  final double screenWidth;
  final double topPadding;
  final ValueChanged<int> onTabChange;

  const _HeroSection({
    required this.screenWidth,
    required this.topPadding,
    required this.onTabChange,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: screenWidth < 600 ? 520 : 620,
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            // FIX: frameBuilder lets hero text/buttons paint immediately;
            // image fades in behind them as it decodes — no blank-screen wait
            child: Image.asset(
              'assets/images/bg.jpg',
              fit: BoxFit.cover,
              cacheWidth: screenWidth < 600 ? 800 : 1200,
              frameBuilder: (ctx, child, frame, wasSynchronouslyLoaded) {
                if (wasSynchronouslyLoaded) return child;
                return AnimatedOpacity(
                  opacity: frame == null ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  child: child,
                );
              },
            ),
          ),

          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xD1000000),
                    Color(0x8C000000),
                    Color(0x4D000000),
                  ],
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                ),
              ),
            ),
          ),

          const Positioned(
            bottom: -60,
            left: -60,
            child: SizedBox(
              width: 220,
              height: 220,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x1FF5A623),
                ),
              ),
            ),
          ),

          Padding(
            padding: EdgeInsets.fromLTRB(24, topPadding + 24, 24, 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.all(Radius.circular(20)),
                    color: Color(0x2DF5A623),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 6,
                          height: 6,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: _kAmber,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        SizedBox(width: 7),
                        Text(
                          '⚡ Campus marketplace — live now',
                          style: TextStyle(
                            color: _kAmber,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: _scale(screenWidth, 20)),

                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Fast hands.\n',
                        style: TextStyle(
                          fontSize: _scale(screenWidth, 36),
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.15,
                          letterSpacing: -0.5,
                        ),
                      ),
                      TextSpan(
                        text: 'Fast deals.',
                        style: TextStyle(
                          fontSize: _scale(screenWidth, 36),
                          fontWeight: FontWeight.w800,
                          color: _kAmber,
                          height: 1.15,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 10),

                Text(
                  'Your campus marketplace.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: _scale(screenWidth, 18),
                    fontWeight: FontWeight.w600,
                    color: const Color(0xE5FFFFFF),
                    letterSpacing: -0.2,
                  ),
                ),

                SizedBox(height: _scale(screenWidth, 14)),

                const Text(
                  'Buy and sell second-hand books & notes within 10km.\n'
                      'Payments held in escrow — released only on handoff.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0x99FFFFFF),
                    fontSize: 13.5,
                    height: 1.6,
                  ),
                ),

                SizedBox(height: _scale(screenWidth, 28)),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _PrimaryButton(
                      label: 'Browse listings',
                      icon: Icons.search_rounded,
                      onTap: () => onTabChange(1),
                    ),
                    const SizedBox(width: 12),
                    _OutlineButton(
                      label: 'Sell something',
                      icon: Icons.add_rounded,
                      onTap: () => onTabChange(2),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _PrimaryButton({required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _kAmber,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: _kDark, size: 16),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: _kDark,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _OutlineButton({required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0x14FFFFFF),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0x40FFFFFF), width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 16),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── STATS BAR ─────────────────────────────────────────────────────────────────
class _StatsBar extends StatelessWidget {
  const _StatsBar();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: _kDark,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _StatItem('10km', 'Radius'),
            _DividerDot(),
            _StatItem('100%', 'Escrow Safe'),
            _DividerDot(),
            _StatItem('Free', 'To List'),
            _DividerDot(),
            _StatItem('Fast', 'Handoff'),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  const _StatItem(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: _kAmber,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: Color(0x61FFFFFF),
            fontSize: 10,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }
}

class _DividerDot extends StatelessWidget {
  const _DividerDot();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 4,
      height: 4,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color(0x1FFFFFFF),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

// ── HOW IT WORKS ──────────────────────────────────────────────────────────────
class _HowItWorksSection extends StatelessWidget {
  final double screenWidth;
  const _HowItWorksSection({required this.screenWidth});

  @override
  Widget build(BuildContext context) {
    final cards = [
      _StepCard(
        number: '01',
        icon: Icons.bolt_rounded,
        iconColor: _kAmber,
        iconBg: _kAmberBg,
        title: 'List in 60 seconds',
        desc: 'Set a title, price and location. Your listing goes live instantly on campus.',
        screenWidth: screenWidth,
      ),
      _StepCard(
        number: '02',
        icon: Icons.location_on_rounded,
        iconColor: _kBlue,
        iconBg: _kBlueBg,
        title: 'Match nearby',
        desc: 'Buyers within 10km see your listing instantly. Chat directly in the app.',
        screenWidth: screenWidth,
      ),
      _StepCard(
        number: '03',
        icon: Icons.verified_rounded,
        iconColor: _kGreen,
        iconBg: _kGreenBg,
        title: 'Meet & get paid',
        desc: 'Confirm handoff in app. Payment releases instantly to your account.',
        screenWidth: screenWidth,
      ),
    ];

    return ColoredBox(
      color: _kBg,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 20),
        child: Column(
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0x1FF5A623),
                borderRadius: BorderRadius.all(Radius.circular(20)),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                child: Text(
                  'HOW IT WORKS',
                  style: TextStyle(
                    color: _kAmber,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Three steps.\nZero hassle.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: _scale(screenWidth, 26),
                fontWeight: FontWeight.w800,
                color: _kDark,
                height: 1.2,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 40),
            screenWidth < 600
                ? Column(
              children: [
                cards[0],
                const SizedBox(height: 16),
                cards[1],
                const SizedBox(height: 16),
                cards[2],
              ],
            )
                : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: cards[0]),
                const SizedBox(width: 16),
                Expanded(child: cards[1]),
                const SizedBox(width: 16),
                Expanded(child: cards[2]),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  final String number;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String desc;
  final double screenWidth;

  const _StepCard({
    required this.number,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.desc,
    required this.screenWidth,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: screenWidth < 600 ? double.infinity : null,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x0F000000)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 40,
                height: 40,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
              ),
              const Spacer(),
              Text(
                number,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0x1F000000),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _kDark,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            desc,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0x73000000),
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}

// ── TRUST SECTION ─────────────────────────────────────────────────────────────
class _TrustSection extends StatelessWidget {
  final double screenWidth;
  const _TrustSection({required this.screenWidth});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _kDark,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
        child: Column(
          children: [
            Text(
              'Built on trust',
              style: TextStyle(
                fontSize: _scale(screenWidth, 22),
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Every feature designed to protect you',
              style: TextStyle(fontSize: 13, color: Color(0x61FFFFFF)),
            ),
            const SizedBox(height: 32),
            const _TrustItem(
              icon: Icons.lock_rounded,
              iconColor: _kAmber,
              iconBg: _kAmberIconBg,
              title: 'Escrow payments',
              desc: 'Money held safely until you confirm you received the item.',
            ),
            const _TrustItem(
              icon: Icons.verified_user_rounded,
              iconColor: Color(0xFF4CAF7D),
              iconBg: _kGreenIconBg,
              title: 'Verified students only',
              desc: 'College email required. Every seller is a real campus student.',
            ),
            const _TrustItem(
              icon: Icons.location_on_rounded,
              iconColor: Color(0xFF5B8DEF),
              iconBg: _kBlueIconBg,
              title: 'Up to 10km radius',
              desc: 'Only listings near you. Meet quickly at a convenient campus spot.',
            ),
            const _TrustItem(
              icon: Icons.star_rounded,
              iconColor: Color(0xFFFF9800),
              iconBg: _kOrangeIconBg,
              title: 'Ratings after every deal',
              desc: 'Both parties rated. Bad sellers pushed down automatically.',
              isLast: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _TrustItem extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String desc;
  final bool isLast;

  const _TrustItem({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.desc,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: Color(0x0FFFFFFF))),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 40,
              height: 40,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    desc,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0x61FFFFFF),
                      height: 1.5,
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

// ── CTA SECTION ───────────────────────────────────────────────────────────────
class _CTASection extends StatelessWidget {
  final double screenWidth;
  final ValueChanged<int> onTabChange;
  const _CTASection({required this.screenWidth, required this.onTabChange});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _kBg,
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 52, horizontal: 24),
          child: Column(
            children: [
              const SizedBox(
                width: 60,
                height: 60,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0x1FF5A623),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.bolt_rounded, color: _kAmber, size: 28),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Ready to sell?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: _scale(screenWidth, 24),
                  fontWeight: FontWeight.w800,
                  color: _kDark,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'List your first item in 60 seconds.\nNo fees to list. Ever.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0x73000000),
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 28),
              Material(
                color: _kDark,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: () => onTabChange(2),
                  borderRadius: BorderRadius.circular(14),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, color: _kAmber, size: 18),
                        SizedBox(width: 10),
                        Text(
                          'Post your first listing',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Trusted by students on your campus',
                style: TextStyle(fontSize: 12, color: Color(0x42000000)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}