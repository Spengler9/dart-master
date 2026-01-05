import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../utils/platform_utils.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isMobile = PlatformUtils.isMobileLayout(context);
    
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF0A1628),
              Color(0xFF1A2C42),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              SizedBox(height: isMobile ? 20 : 40),
              _buildLogo(isMobile),
              SizedBox(height: isMobile ? 15 : 30),
              _buildGameModes(context, isMobile),
              _buildFooter(context, isMobile),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogo(bool isMobile) {
    return Expanded(
      flex: 3,
      child: Center(
        child: SvgPicture.asset(
          'assets/images/logo.svg',
          width: isMobile ? 300 : 600,
          fit: BoxFit.contain,
        ),
      ),
    );
  }

  Widget _buildGameModes(BuildContext context, bool isMobile) {
    return Expanded(
      flex: 2,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isMobile ? 600 : 900),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: isMobile ? 20 : 40),
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: GameModeButton(
                          title: 'X01',
                          subtitle: 'Der Klassiker',
                          iconData: MdiIcons.target,
                          gradientColors: const [
                            Color(0xFF2A3F5F),
                            Color(0xFF3D5A7C),
                          ],
                          borderColor: const Color(0xFF4A7DB8),
                          iconColor: const Color(0xFF6EA8FF),
                          titleColor: const Color(0xFF6EA8FF),
                          onTap: () => Navigator.pushNamed(context, '/x01-setup'),
                        ),
                      ),
                      SizedBox(width: isMobile ? 8 : 16),
                      Expanded(
                        child: GameModeButton(
                          title: 'Cricket',
                          subtitle: 'Taktik & Präzision',
                          iconData: MdiIcons.swordCross,
                          gradientColors: const [
                            Color(0xFF1E4A3A),
                            Color(0xFF2D6B52),
                          ],
                          borderColor: const Color(0xFF3AA76D),
                          iconColor: const Color(0xFF41D19F),
                          titleColor: const Color(0xFF41D19F),
                          onTap: () => Navigator.pushNamed(context, '/cricket-setup'),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: isMobile ? 8 : 12),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: GameModeButton(
                          title: 'Raid Boss',
                          subtitle: 'Mechanik & DPS',
                          iconData: MdiIcons.skullOutline,
                          gradientColors: const [
                            Color(0xFF3A2A38),
                            Color(0xFF5A3A4F),
                          ],
                          borderColor: const Color(0xFF8B4A5F),
                          iconColor: const Color(0xFFFF6E61),
                          titleColor: const Color(0xFFFF8A80),
                          onTap: () => Navigator.pushNamed(context, '/raid-boss-setup'),
                        ),
                      ),
                      SizedBox(width: isMobile ? 8 : 16),
                      Expanded(
                        child: GameModeButton(
                          title: 'RPG Dungeon',
                          subtitle: 'Loot, Fallen & PvP',
                          iconData: MdiIcons.ghost,
                          gradientColors: const [
                            Color(0xFF3A2C5B),
                            Color(0xFF5A3C7F),
                          ],
                          borderColor: const Color(0xFF9B5AB7),
                          iconColor: const Color(0xFFD7A6FF),
                          titleColor: const Color(0xFFD7A6FF),
                          onTap: () => Navigator.pushNamed(context, '/rpg-setup'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context, bool isMobile) {
    return Padding(
      padding: EdgeInsets.all(isMobile ? 8 : 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton.icon(
            onPressed: () => Navigator.pushNamed(context, '/players'),
            icon: Icon(
              Icons.people,
              color: Colors.white70,
              size: isMobile ? 18 : 20,
            ),
            label: Text(
              'Spieler',
              style: TextStyle(
                color: Colors.white70,
                fontSize: isMobile ? 11 : 12,
              ),
            ),
          ),
          Text(
            '(by Akira, Spengler and G)',
            style: TextStyle(
              color: Colors.white38,
              fontSize: isMobile ? 9 : 10,
            ),
          ),
        ],
      ),
    );
  }
}

class GameModeButton extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData iconData;
  final List<Color> gradientColors;
  final Color borderColor;
  final Color? iconColor;
  final Color? titleColor;
  final VoidCallback onTap;

  const GameModeButton({
    Key? key,
    required this.title,
    required this.subtitle,
    required this.iconData,
    required this.gradientColors,
    required this.borderColor,
    this.iconColor,
    this.titleColor,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isMobile = PlatformUtils.isMobileLayout(context);
    
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
        border: Border.all(
          color: borderColor.withOpacity(0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: borderColor.withOpacity(0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: gradientColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
            ),
            child: Container(
              padding: EdgeInsets.all(isMobile ? 12 : 16),
              child: Stack(
                children: [
                  Positioned(
                    top: 2,
                    right: 2,
                    child: Icon(
                      iconData,
                      size: isMobile ? 32 : 44,
                      color: (iconColor ?? Colors.white).withOpacity(0.9),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    bottom: 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: titleColor ?? Colors.white,
                            fontSize: isMobile ? 18 : 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.75),
                            fontSize: isMobile ? 10 : 12,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
