import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

class ParentPinDialog extends StatefulWidget {
  const ParentPinDialog({
    super.key,
    required this.expectedPin,
  });

  final String expectedPin;

  static Future<bool> show(BuildContext context, String expectedPin) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => ParentPinDialog(expectedPin: expectedPin),
    );
    return result ?? false;
  }

  @override
  State<ParentPinDialog> createState() => _ParentPinDialogState();
}

class _ParentPinDialogState extends State<ParentPinDialog> {
  String _entered = '';
  String? _error;

  void _tapDigit(String digit) {
    if (_entered.length >= 4) return;
    setState(() {
      _entered += digit;
      _error = null;
    });
    if (_entered.length == 4) {
      if (_entered == widget.expectedPin) {
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _error = 'PIN salah. Coba lagi (default: 1234).';
          _entered = '';
        });
      }
    }
  }

  void _backspace() {
    if (_entered.isEmpty) return;
    setState(() {
      _entered = _entered.substring(0, _entered.length - 1);
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.oceanMid.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lock_rounded, color: AppTheme.oceanMid, size: 28),
            ),
            const SizedBox(height: 12),
            const Text(
              'Mode Orang Tua',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'Masukkan 4 digit PIN orang tua\n(PIN awal: 1234)',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppTheme.inkMuted),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (i) {
                final filled = i < _entered.length;
                return Container(
                  width: 16,
                  height: 16,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled ? AppTheme.oceanMid : const Color(0xFFE2E8F0),
                  ),
                );
              }),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: Colors.redAccent, fontSize: 12),
              ),
            ],
            const SizedBox(height: 18),
            GridView.count(
              shrinkWrap: true,
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.5,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (var d = 1; d <= 9; d++) _numBtn('$d'),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Batal'),
                ),
                _numBtn('0'),
                IconButton(
                  onPressed: _backspace,
                  icon: const Icon(Icons.backspace_outlined),
                ),
              ],
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _numBtn(String digit) {
    return ElevatedButton(
      onPressed: () => _tapDigit(digit),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFF1F5F9),
        foregroundColor: AppTheme.inkDark,
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Text(
        digit,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      ),
    );
  }
}
