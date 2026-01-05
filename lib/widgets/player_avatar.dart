import 'package:flutter/material.dart';
import 'dart:io';
import '../models/player.dart';

class PlayerAvatar extends StatelessWidget {
  final Player player;
  final double radius;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const PlayerAvatar({
    Key? key,
    required this.player,
    this.radius = 20,
    this.backgroundColor,
    this.foregroundColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // KORRIGIERT: avatarPath statt photoPath
    if (player.avatarPath != null && player.avatarPath!.isNotEmpty) {
      try {
        return CircleAvatar(
          radius: radius,
          backgroundImage: FileImage(File(player.avatarPath!)),
          backgroundColor: backgroundColor,
        );
      } catch (e) {
        // Fallback wenn Bild nicht geladen werden kann
      }
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor ?? const Color(0xFF4A6FA5),
      foregroundColor: foregroundColor ?? Colors.white,
      child: Text(
        player.name.isNotEmpty ? player.name[0].toUpperCase() : '?',
        style: TextStyle(
          fontSize: radius * 0.8,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
