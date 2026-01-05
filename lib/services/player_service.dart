import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/player.dart';

class PlayerService {
  static const String _storageKey = 'players';
  static SharedPreferences? _prefs;

  // HINZUGEFÜGT: init() Methode
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  Future<SharedPreferences> get _preferences async {
    if (_prefs != null) return _prefs!;
    _prefs = await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<List<Player>> getPlayers() async {
    try {
      final prefs = await _preferences;
      final String? playersJson = prefs.getString(_storageKey);
      
      if (playersJson == null || playersJson.isEmpty) {
        return [];
      }

      final List<dynamic> decoded = json.decode(playersJson);
      return decoded.map((json) => Player.fromJson(json)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> addPlayer(Player player) async {
    try {
      final players = await getPlayers();
      players.add(player);
      await _savePlayers(players);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updatePlayer(Player player) async {
    try {
      final players = await getPlayers();
      final index = players.indexWhere((p) => p.id == player.id);
      
      if (index != -1) {
        players[index] = player;
        await _savePlayers(players);
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deletePlayer(String id) async {
    try {
      final players = await getPlayers();
      players.removeWhere((p) => p.id == id);
      await _savePlayers(players);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _savePlayers(List<Player> players) async {
    try {
      final prefs = await _preferences;
      final playersJson = json.encode(players.map((p) => p.toJson()).toList());
      await prefs.setString(_storageKey, playersJson);
    } catch (e) {
      rethrow;
    }
  }
}
