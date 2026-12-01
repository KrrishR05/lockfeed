import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/theme.dart';
import 'widgets.dart';

/// Required by Google Play's Misleading Claims policy for apps that include government
/// information: a clear non-official disclaimer plus links to the original sources.
const kNotGovernmentDisclaimer =
    'LockFeed is an independent study app. It is not affiliated with, endorsed by, or acting on behalf of '
    'any government entity, including UPSC, any state Public Service Commission, NTA, NCERT or any ministry. Questions are for practice only; '
    'always check official sources for exam notices and authoritative information.';

const kOfficialSources = <(String, String, String)>[
  ('Constitution of India', 'Legislative Department, Government of India', 'https://legislative.gov.in/constitution-of-india/'),
  ('UPSC exams', 'Union Public Service Commission', 'https://upsc.gov.in'),
  ('State PSC exams', 'Kerala Public Service Commission', 'https://www.keralapsc.gov.in'),
  ('State PSC exams', 'Tamil Nadu Public Service Commission', 'https://www.tnpsc.gov.in'),
  ('State PSC exams', 'Maharashtra Public Service Commission', 'https://mpsc.gov.in'),
  ('State PSC exams', 'Uttar Pradesh Public Service Commission', 'https://uppsc.up.nic.in'),
  ('State PSC exams', 'Bihar Public Service Commission', 'https://bpsc.bih.nic.in'),
  ('State PSC exams', 'Rajasthan Public Service Commission', 'https://rpsc.rajasthan.gov.in'),
  ('State PSC exams', 'West Bengal Public Service Commission', 'https://wbpsc.gov.in'),
  ('SSC exams', 'Staff Selection Commission', 'https://ssc.gov.in'),
  ('JEE Main', 'National Testing Agency', 'https://jeemain.nta.nic.in'),
  ('NEET (UG)', 'National Testing Agency', 'https://neet.nta.nic.in'),
  ('School textbooks', 'NCERT', 'https://ncert.nic.in/textbook.php'),
  ('Banking & economy', 'Reserve Bank of India', 'https://www.rbi.org.in'),
  ('Space missions', 'Indian Space Research Organisation', 'https://www.isro.gov.in'),
  ('Environment & wildlife', 'Ministry of Environment, Forest and Climate Change', 'https://moef.gov.in'),
  ('National portal', 'Government of India', 'https://www.india.gov.in'),
];

/// Exam/government-related categories that show the short disclaimer line.
const kGovCategories = {'upsc', 'state', 'jee', 'neet', 'gk', 'geo'};

/// The disclaimer under a question: only where the question can touch government information
/// (civil services, State PSC, Indian polity/economy GK). Not on science, maths or trivia.
bool showsGovDisclaimer(String category, String? topic) => switch (category) {
      'upsc' || 'state' => true,
      'gk' => const {'India', 'Banking & economy', 'Static GK'}.contains(topic),
      'geo' => topic == 'Indian geography',
      _ => false,
    };

Future<void> openSources(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SourcesScreen()));

class SourcesScreen extends StatelessWidget {
  const SourcesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    return Scaffold(
      appBar: AppBar(title: const Text('Sources & disclaimer')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Panel(
            color: lf.accentSoft,
            borderColor: Colors.transparent,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, color: context.cs.primary),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Not an official government app',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(kNotGovernmentDisclaimer, style: TextStyle(height: 1.45)),
          const SectionTitle('Official sources'),
          Text(
            'Questions about the Constitution, exams, the economy, science and geography are based on '
            'publicly available material from these official websites:',
            style: TextStyle(color: lf.muted, height: 1.4),
          ),
          const SizedBox(height: 12),
          for (final s in kOfficialSources) ...[
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onTap: () => launchUrl(Uri.parse(s.$3), mode: LaunchMode.externalApplication),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.$1, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(s.$2, style: TextStyle(color: lf.muted, fontSize: 12.5)),
                        const SizedBox(height: 2),
                        Text(s.$3, style: TextStyle(color: context.cs.primary, fontSize: 12.5)),
                      ],
                    ),
                  ),
                  Icon(Icons.open_in_new_rounded, size: 18, color: lf.muted),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          Text(
            'Found a mistake? Email us (Settings → Send feedback) and it will be fixed in the next update.',
            style: TextStyle(color: lf.muted, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

/// One-line disclaimer shown under exam-style questions and on the Topics screen.
class DisclaimerLine extends StatelessWidget {
  const DisclaimerLine({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    return InkWell(
      onTap: () => openSources(context),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, size: 15, color: lf.muted),
            const SizedBox(width: 6),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: compact
                      ? 'Practice question. Not an official government source. '
                      : 'LockFeed is not affiliated with UPSC, NTA, NCERT or any government body. ',
                  children: [
                    TextSpan(
                      text: 'Sources',
                      style: TextStyle(color: context.cs.primary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                style: TextStyle(color: lf.muted, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
