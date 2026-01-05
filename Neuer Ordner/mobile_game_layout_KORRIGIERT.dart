import 'package:flutter/material.dart';

class MobileGameLayout extends StatefulWidget {
  final String title;
  final VoidCallback? onInfoPressed;
  final Widget topInfo;
  final Widget centerContent;
  final Widget keyboard;

  const MobileGameLayout({
    Key? key,
    required this.title,
    this.onInfoPressed,
    required this.topInfo,
    required this.centerContent,
    required this.keyboard,
  }) : super(key: key);

  @override
  State<MobileGameLayout> createState() => _MobileGameLayoutState();
}

class _MobileGameLayoutState extends State<MobileGameLayout> {
  bool _keyboardVisible = false;

  // ✅ Öffentliche Methoden zum Steuern der Tastatur
  void closeKeyboard() {
    if (mounted && _keyboardVisible) {
      setState(() {
        _keyboardVisible = false;
      });
    }
  }

  void openKeyboard() {
    if (mounted && !_keyboardVisible) {
      setState(() {
        _keyboardVisible = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const panelHeight = 400.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: const Color(0xFF1A2C42),
        actions: [
          if (widget.onInfoPressed != null)
            IconButton(
              icon: const Icon(Icons.info_outline),
              onPressed: widget.onInfoPressed,
            ),
        ],
      ),
      body: Stack(
        children: [
          // Hauptinhalt: Top-Info + Board
          Column(
            children: [
              widget.topInfo,
              Expanded(
                child: Container(
                  color: const Color(0xFF0A1628),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: widget.centerContent,
                    ),
                  ),
                ),
              ),
            ],
          ),

          // Handle unten mittig
          if (!_keyboardVisible)
            Positioned(
              left: 0,
              right: 0,
              bottom: 16,
              child: Center(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _keyboardVisible = true;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A2C42),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black54,
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.keyboard_arrow_up,
                      color: Colors.white70,
                      size: 28,
                    ),
                  ),
                ),
              ),
            ),

          // Overlay + Slide-Up Keyboard Panel
          if (_keyboardVisible) ...[
            // Dunkler Overlay zum Schließen
            Positioned.fill(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _keyboardVisible = false;
                  });
                },
                child: Container(
                  color: Colors.black54,
                ),
              ),
            ),

            // Keyboard Panel
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: GestureDetector(
                onTap: () {}, // Verhindert Schließen bei Tap auf Panel
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOut,
                  height: panelHeight,
                  decoration: const BoxDecoration(
                    color: Color(0xFF0A1628),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black87,
                        blurRadius: 16,
                        offset: Offset(0, -4),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      child: Column(
                        children: [
                          // Handle zum Schließen
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _keyboardVisible = false;
                              });
                            },
                            child: Container(
                              width: 50,
                              height: 5,
                              decoration: BoxDecoration(
                                color: Colors.white30,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Expanded(
                            child: SingleChildScrollView(
                              child: widget.keyboard,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
