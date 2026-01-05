import 'package:flutter/material.dart';

class DartInputKeyboard extends StatefulWidget {
  final Function(int number, int multiplier) onHit;
  final VoidCallback onMiss;
  final VoidCallback? onUndo;
  final bool enabled;
  final int? currentThrow;
  final int? dartsRemaining;

  const DartInputKeyboard({
    Key? key,
    required this.onHit,
    required this.onMiss,
    this.onUndo,
    this.enabled = true,
    this.currentThrow,
    this.dartsRemaining,
  }) : super(key: key);

  @override
  State<DartInputKeyboard> createState() => _DartInputKeyboardState();
}

class _DartInputKeyboardState extends State<DartInputKeyboard> {
  int _selectedMultiplier = 1;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2C42),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ✅ EINHEITLICHE WURF-ANZEIGE mit Dartpfeil
          if (widget.currentThrow != null || widget.dartsRemaining != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF2C3E50),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white24, width: 2),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Darts: ',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ...List.generate(3, (index) {
                    final dartNumber = index + 1;
                    final isAvailable = (widget.dartsRemaining ?? 3) >= dartNumber;
                    
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Icon(
                        Icons.my_location,
                        size: 20,
                        color: isAvailable 
                          ? Colors.green 
                          : Colors.white.withOpacity(0.3),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],

          // Multiplier Tabs
          Row(
            children: [
              Expanded(child: _buildMultiplierTab('SINGLE', 1)),
              const SizedBox(width: 8),
              Expanded(child: _buildMultiplierTab('DOUBLE', 2)),
              const SizedBox(width: 8),
              Expanded(child: _buildMultiplierTab('TRIPLE', 3)),
            ],
          ),
          const SizedBox(height: 12),

          // Number Grid (4x5)
          GridView.count(
            shrinkWrap: true,
            crossAxisCount: 5,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.2,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (int i = 1; i <= 20; i++) _buildNumberButton(i),
            ],
          ),
          const SizedBox(height: 8),

          // Bottom Row: Bull, Miss, Undo
          Row(
            children: [
              Expanded(child: _buildBullButton()),
              const SizedBox(width: 8),
              Expanded(
                child: _buildActionButton(
                  'MISS',
                  const Color(0xFFD9534F),
                  () {
                    widget.onMiss();
                    _resetToSingle();
                  },
                ),
              ),
              if (widget.onUndo != null) ...[
                const SizedBox(width: 8),
                SizedBox(
                  width: 60,
                  child: _buildActionButton(
                    '↶',
                    const Color(0xFF5A6C7D),
                    widget.onUndo!,
                    fontSize: 24,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  void _resetToSingle() {
    if (_selectedMultiplier != 1) {
      setState(() {
        _selectedMultiplier = 1;
      });
    }
  }

  Widget _buildMultiplierTab(String label, int multiplier) {
    final isSelected = _selectedMultiplier == multiplier;
    return InkWell(
      onTap: widget.enabled
          ? () => setState(() => _selectedMultiplier = multiplier)
          : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF5A8FD4)
              : const Color(0xFF1A2C42),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : Colors.white60,
          ),
        ),
      ),
    );
  }

  Widget _buildNumberButton(int number) {
    final isHighValue = number >= 16 && number <= 20;
    return ElevatedButton(
      onPressed: widget.enabled
          ? () {
              widget.onHit(number, _selectedMultiplier);
              _resetToSingle();
            }
          : null,
      style: ElevatedButton.styleFrom(
        backgroundColor:
            isHighValue ? const Color(0xFF3D4E60) : const Color(0xFF2C3E50),
        foregroundColor: Colors.white,
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: Text(
        number.toString(),
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildBullButton() {
    final isTriple = _selectedMultiplier == 3;
    final isDisabled = isTriple || !widget.enabled;

    return SizedBox(
      height: 45,
      child: ElevatedButton(
        onPressed: isDisabled
            ? null
            : () {
                final bullMultiplier = _selectedMultiplier == 2 ? 2 : 1;
                widget.onHit(25, bullMultiplier);
                _resetToSingle();
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: isDisabled
              ? const Color(0xFF3A3A3A)
              : const Color(0xFF1A2C42),
          foregroundColor: isDisabled ? Colors.white38 : Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'BULL',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(
    String label,
    Color color,
    VoidCallback onPressed, {
    double fontSize = 13,
  }) {
    return SizedBox(
      height: 45,
      child: ElevatedButton(
        onPressed: widget.enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}
