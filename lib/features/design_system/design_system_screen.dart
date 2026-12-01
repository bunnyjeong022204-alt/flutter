import 'package:flutter/material.dart';

import '../../app/theme/theme.dart';
import '../../widgets/buttons.dart';
import '../../widgets/paper_card.dart';
import '../../widgets/phone_layers.dart';
import '../../widgets/stitch_icon.dart';
import '../../widgets/stud_text.dart';

/// 디자인 시스템 미리보기. Phase 2(전화기 인트로)가 생기기 전까지 앱의 첫 화면.
/// 토큰과 기본 부품이 실제 기기·웹에서 어떻게 보이는지 확인하는 용도.
class DesignSystemScreen extends StatelessWidget {
  const DesignSystemScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NCPaperBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 48),
                children: const [
                  _Section('COLOR', _Palette()),
                  _Section('TYPE', _TypeSamples()),
                  _Section('PAPER SLIPS', _Slips()),
                  _Section('STITCH ICONS', _Stitches()),
                  _Section('STUD TEXT', _Studs()),
                  _Section('CONTROLS', _Controls()),
                  _Section('INDEX CARD', _Index()),
                  _Section('TELEPHONE', _Phones()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.child);

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 36),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        NCLabel(title),
        const SizedBox(height: 4),
        Container(height: 1, color: NCColors.hairline.withAlpha(110)),
        const SizedBox(height: 16),
        child,
      ]),
    );
  }
}

class _Palette extends StatelessWidget {
  const _Palette();

  static const _swatches = [
    ('paperMint', NCColors.paperMint),
    ('lilac', NCColors.lilac),
    ('rosePink', NCColors.rosePink),
    ('cherryBurgundy', NCColors.cherryBurgundy),
    ('chromeSilver', NCColors.chromeSilver),
    ('cocoaBrown', NCColors.cocoaBrown),
    ('inkBlack', NCColors.inkBlack),
    ('cream', NCColors.cream),
    ('slipPaper', NCColors.slipPaper),
    ('memoPaper', NCColors.memoPaper),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 10, runSpacing: 12, children: [
      for (final (name, color) in _swatches)
        SizedBox(
          width: 88,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              height: 48,
              decoration: BoxDecoration(
                color: color,
                border: Border.all(color: Colors.black.withAlpha(25)),
                borderRadius: BorderRadius.circular(NCRadius.paper),
              ),
            ),
            const SizedBox(height: 5),
            Text(name, style: NCTypography.caption.copyWith(fontSize: 10)),
            Text(
              '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
              style: NCTypography.caption.copyWith(fontSize: 10, color: NCColors.textHint),
            ),
          ]),
        ),
    ]);
  }
}

class _TypeSamples extends StatelessWidget {
  const _TypeSamples();

  @override
  Widget build(BuildContext context) {
    return const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('느좋체 · UI', style: NCTypography.label),
      SizedBox(height: 8),
      Text('오늘의 한 땀', style: NCTypography.display),
      Text('통화 기록', style: NCTypography.title),
      Text('오늘의 이야기를 한 장의 기록으로 남겼습니다.', style: NCTypography.body),
      Row(children: [
        Text('00:03:21', style: NCTypography.timer),
        SizedBox(width: 8),
        Text('통화 중', style: NCTypography.callState),
      ]),
      Text('오늘의 이야기를 한 조각 남겨주세요.', style: NCTypography.caption),
      SizedBox(height: 20),
      Text('에이투지체 · 대화 채팅', style: NCTypography.label),
      SizedBox(height: 8),
      Text('여보세요? 오늘 하루는 어떠셨어요?', style: NCTypography.chatBot),
      Text('오늘은 회사에서 발표를 했어요', style: NCTypography.chatUser),
      Text('오늘 · 23:40', style: NCTypography.chatDate),
    ]);
  }
}

class _Slips extends StatelessWidget {
  const _Slips();

  @override
  Widget build(BuildContext context) {
    return const Column(children: [
      NCPaperSlip(text: '여보세요? 안녕하세요. 오늘 하루는 어떠셨어요?'),
      SizedBox(height: NCSpacing.messageGap),
      NCPaperSlip(text: '오늘은 회사에서 발표를 했어요', fromUser: true),
      SizedBox(height: NCSpacing.messageGap),
      NCPaperSlip(text: '그랬군요. 그때는 어떤 기분이 드셨어요?'),
    ]);
  }
}

class _Stitches extends StatelessWidget {
  const _Stitches();

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      const Positioned.fill(child: NCStitchFabric()),
      Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(spacing: 18, runSpacing: 18, children: [
          for (final s in NCStitch.values) NCStitchIcon(s, size: 40, color: NCColors.cocoaBrown),
          const NCStitchIcon(NCStitch.heart, size: 40, color: NCColors.cherryBurgundy, progress: .5),
        ]),
      ),
    ]);
  }
}

class _Studs extends StatelessWidget {
  const _Studs();

  @override
  Widget build(BuildContext context) {
    return const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      NCStudText('오늘도 수놓았어요', fontSize: 34),
      SizedBox(height: 8),
      NCStudText('Confirmed', fontSize: 40),
      SizedBox(height: 8),
      Text('스터드 텍스트는 확정 순간에만 씁니다.', style: NCTypography.caption),
    ]);
  }
}

class _Controls extends StatefulWidget {
  const _Controls();

  @override
  State<_Controls> createState() => _ControlsState();
}

class _ControlsState extends State<_Controls> {
  bool _sound = false;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        NCRoundToggle(
          icon: _sound ? Icons.volume_up_outlined : Icons.volume_off_outlined,
          semanticLabel: _sound ? '효과음 끄기' : '효과음 켜기',
          active: _sound,
          onPressed: () => setState(() => _sound = !_sound),
        ),
        const SizedBox(width: 12),
        NCPrimaryButton(label: '끊기', onPressed: () {}),
      ]),
      const SizedBox(height: 16),
      Transform.rotate(
        angle: NCTilt.composer,
        child: DecoratedBox(
          decoration: NCPaper.cream.decoration(
            border: Border.all(color: const Color(0xFFD4CDBF)),
            boxShadow: NCShadows.paper,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 7, 7, 7),
            child: Row(children: [
              const Expanded(
                child: TextField(
                  style: NCTypography.chatInput,
                  decoration: InputDecoration(
                    hintText: '오늘 있었던 일을 적어주세요…',
                    hintStyle: NCTypography.chatHint,
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
              NCDialSendButton(onPressed: () {}),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 8),
      const Text('입력창은 에이투지체, 아래 안내 문구는 느좋체예요.', style: NCTypography.caption),
    ]);
  }
}

class _Index extends StatelessWidget {
  const _Index();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: NCIndexCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          NCLabel('CALL ARCHIVE / 001'),
          SizedBox(height: 10),
          Text('오늘의 한 땀', style: NCTypography.display),
          SizedBox(height: 14),
          Text('완벽하지 않아도, 오늘은 오늘대로 충분합니다.', style: NCTypography.body),
        ]),
      ),
    );
  }
}

class _Phones extends StatelessWidget {
  const _Phones();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: NCColors.pureWhite,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      child: const Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: Column(children: [NCPhoneLayers(pick: 0), Text('받침 위 (울림)', style: NCTypography.caption)])),
        SizedBox(width: 8),
        Expanded(child: Column(children: [NCPhoneLayers(pick: 1), Text('들었을 때', style: NCTypography.caption)])),
      ]),
    );
  }
}
