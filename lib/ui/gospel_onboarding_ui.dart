import 'package:flutter/material.dart';
import 'package:by_faith_app/ui/gospel_profile_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../theme/app_theme.dart';

class _Step {
  final IconData icon;
  final String title;
  final String? subtitle;
  final List<String> paragraphs;
  const _Step({required this.icon, required this.title, this.subtitle, required this.paragraphs});
}

const List<_Step> _steps = [
  _Step(
    icon: Icons.wb_sunny_rounded,
    title: 'Welcome',
    subtitle: 'What is the Romans Road to salvation?',
    paragraphs: ['The Romans Road to salvation is a way of explaining the good news of salvation using verses from the book of Romans. The Romans Road is a simple yet powerful method of explaining why we need salvation, how God provided salvation, how we can receive salvation, and what are the results of salvation.'],
  ),
  _Step(
    icon: Icons.cloud_rounded,
    title: 'Sin',
    paragraphs: ['The first verse on the Romans Road to salvation is Romans 3:23, “For all have sinned, and come short of the glory of God.” We have all sinned. We have all done things that are displeasing to God. There is no one who is innocent. Romans 3:10-18 gives a detailed picture of what sin looks like in our lives.'],
  ),
  _Step(
    icon: Icons.gavel_rounded,
    title: 'Judgement',
    paragraphs: ['The second Scripture on the Romans Road to salvation, Romans 6:23a, teaches us about the consequences of sin: “For the wages of sin is death.” The punishment that we have earned for our sins is death. Not just physical death, but eternal death!'],
  ),
  _Step(
    icon: Icons.card_giftcard_rounded,
    title: 'Gift',
    paragraphs: ['The third verse on the Romans Road to salvation picks up in the middle of Romans 6:23b: “But the gift of God is eternal life through Jesus Christ our Lord.” Romans 5:8 declares, “But God demonstrates His own love toward us, in that while we were still sinners, Christ died for us.” Jesus Christ died for us! Jesus’ death paid for the price of our sins. Jesus’ resurrection proves that God accepted Jesus’ death as the payment for our sins.'],
  ),
  _Step(
    icon: Icons.favorite_rounded,
    title: 'Believe',
    paragraphs: ['The fourth stop on the Romans Road to salvation is Romans 10:9, “That if you confess with your mouth Jesus as Lord, and believe in your heart that God raised Him from the dead, you will be saved.” Because of Jesus’ death on our behalf, all we have to do is believe in Him, trusting His death as the payment for our sins - and we will be saved! Romans 10:13 says it again, “for everyone who calls on the name of the Lord will be saved.” Jesus died to pay the penalty for our sins and rescue us from eternal death. Salvation, the forgiveness of sins, is available to anyone who will trust in Jesus Christ as Lord and Savior.'],
  ),
  _Step(
    icon: Icons.auto_awesome_rounded,
    title: 'Faith',
    paragraphs: ['The final aspect of the Romans Road to salvation is the results of salvation. Romans 5:1 has this wonderful message: “Therefore, since we have been justified through faith, we have peace with God through our Lord Jesus Christ.” Through Jesus Christ we can have a relationship of peace with God. Romans 8:1 says, “Therefore, there is now no condemnation for those who are in Christ Jesus." Because of Jesus’ death on our behalf, we will never be condemned for our sins. Finally, we have this precious promise of God from Romans 8:38-39: “For I am convinced that neither death nor life, neither angels nor demons, neither the present nor the future, nor any powers, neither height nor depth, nor anything else in all creation, will be able to separate us from the love of God that is in Christ Jesus our Lord.”'],
  ),
  _Step(
    icon: Icons.front_hand_rounded,
    title: 'Decision',
    paragraphs: [
      'Would you like to follow the Romans Road to salvation? If so, here is a simple prayer you can pray to God. Saying this prayer is a way to declare to God that you are relying on Jesus Christ for your salvation. The words themselves will not save you. Only faith in Jesus Christ can provide salvation! “God, I know that I have sinned against you and am deserving of punishment. But Jesus Christ took the punishment that I deserve so that through faith in Him I could be forgiven. With your help, I place my trust in You for salvation. Thank You for Your wonderful grace and forgiveness - the gift of eternal life! Amen!”',
      'Have you made a decision for Christ because of what you have learned through the Romans Road to salvation? If so, please click on the “Fill out Profile".',
      'If you are already a Christian and have recieved Jesus Christ as your personal Saviour anytime other than today? Please click on the “Fill out Profile".',
    ],
  ),
];

class GospelOnboardingUI extends StatefulWidget {
  /// Opened from Settings/menu: Skip and finish simply close the page.
  final bool optional;
  const GospelOnboardingUI({super.key, this.optional = true});

  @override
  State<GospelOnboardingUI> createState() => _GospelOnboardingUIState();
}

class _GospelOnboardingUIState extends State<GospelOnboardingUI> {
  final _controller = PageController();
  int index = 0;

  bool get _isLast => index == _steps.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int i) => _controller.animateToPage(
        i,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.indigoDeep,
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.heroGradient),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset('lib/assets/app_icon/app_icon.png', width: 40, height: 40),
                    ),
                    const SizedBox(width: 12),
                    const Text('Faith',
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    if (!_isLast)
                      TextButton(
                        onPressed: () {
                          _markOnboardingComplete();
                          _navigateToHome(context);
                        },
                        style: TextButton.styleFrom(foregroundColor: Colors.white70),
                        child: Text(widget.optional ? 'Close' : 'Skip'),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _steps.length,
                  onPageChanged: (i) => setState(() => index = i),
                  itemBuilder: (context, i) => _StepView(step: _steps[i], number: i + 1),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      children: [
                        Row(
                          children: List.generate(_steps.length, (i) {
                            return Expanded(
                              child: GestureDetector(
                                onTap: () => _goTo(i),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  margin: const EdgeInsets.symmetric(horizontal: 3),
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: i <= index ? AppTheme.gold : Colors.white24,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            if (index > 0)
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _goTo(index - 1),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: const BorderSide(color: Colors.white38),
                                    minimumSize: const Size(0, 52),
                                  ),
                                  child: const Text('Back'),
                                ),
                              ),
                            if (index > 0) const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: FilledButton(
                                onPressed: _isLast ? _openProfile : () => _goTo(index + 1),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppTheme.gold,
                                  foregroundColor: AppTheme.indigoDeep,
                                  minimumSize: const Size(0, 52),
                                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                ),
                                child: Text(_isLast ? 'Fill out Profile' : 'Next'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openProfile() {
    _markOnboardingComplete(); // Mark onboarding complete when proceeding to profile
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => const GospelProfileUi(isNewProfile: true),
      ),
    );
  }

  void _markOnboardingComplete() async {
    var settingsBox = await Hive.openBox<bool>('appSettings');
    await settingsBox.put('onboardingComplete', true);
  }

  void _navigateToHome(BuildContext context) {
    if (widget.optional && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
     // Clear the navigation stack up to the first route and push home
    if (Navigator.of(context).canPop()) {
       Navigator.of(context).popUntil((route) => route.isFirst);
    }
    Navigator.of(context).pushReplacementNamed('/home');
  }
}

class _StepView extends StatelessWidget {
  final _Step step;
  final int number;
  const _StepView({required this.step, required this.number});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.gold.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(step.icon, color: AppTheme.gold, size: 30),
              ),
              const SizedBox(height: 20),
              Text(
                'STEP $number OF ${_steps.length}  ·  ROMANS ROAD',
                style: const TextStyle(
                  color: AppTheme.gold,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                step.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),
              if (step.subtitle != null) ...[
                const SizedBox(height: 6),
                Text(step.subtitle!,
                    style: const TextStyle(color: Colors.white70, fontSize: 20, fontWeight: FontWeight.w600)),
              ],
              const SizedBox(height: 20),
              for (final p in step.paragraphs) ...[
                Text(p, style: const TextStyle(color: Colors.white, fontSize: 17, height: 1.65)),
                const SizedBox(height: 16),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
