import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/theme/colors.dart';
import '../../app/theme/typography.dart';
import '../../services/sound_service.dart';
import '../../widgets/sound_toggle.dart';

/// 상단: 통화 시간, 상태, 끊기. 서비스 이름은 넣지 않는다.
class CallHeader extends StatefulWidget {
  const CallHeader({
    super.key,
    required this.elapsed,
    required this.onHangUp,
    required this.sound,
  });

  final Duration Function() elapsed;
  final VoidCallback onHangUp;
  final SoundController sound;

  static String format(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  @override
  State<CallHeader> createState() => _CallHeaderState();
}

class _CallHeaderState extends State<CallHeader> {
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0x14FFFFFF),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 73,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                // 좁은 화면이나 큰 글자 설정에서는 시간 표시가 줄어든다.
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        Text(
                          CallHeader.format(widget.elapsed()),
                          style: NCText.timer.copyWith(
                            color: const Color(0xFFF4F0E8),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '통화 중',
                          style: NCText.callState.copyWith(
                            color: const Color(0xCCF4F0E8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SoundToggle(sound: widget.sound, compact: true),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: widget.onHangUp,
                  style: FilledButton.styleFrom(
                    backgroundColor: NCColors.cherryBurgundy,
                    minimumSize: const Size(56, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  child: const Text('끊기', style: NCText.button),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
