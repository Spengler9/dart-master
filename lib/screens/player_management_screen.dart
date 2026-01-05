import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../models/player.dart';
import '../services/player_service.dart';
import '../utils/platform_utils.dart';
import 'player_stats_screen.dart';

class PlayerManagementScreen extends StatefulWidget {
  const PlayerManagementScreen({Key? key}) : super(key: key);

  @override
  State<PlayerManagementScreen> createState() => _PlayerManagementScreenState();
}

class _PlayerManagementScreenState extends State<PlayerManagementScreen> {
  final PlayerService _playerService = PlayerService();
  List<Player> _players = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPlayers();
  }

  Future<void> _loadPlayers() async {
    try {
      final players = await _playerService.getPlayers();
      if (mounted) {
        setState(() {
          _players = players;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Fehler beim Laden: $e')),
        );
      }
    }
  }

  Future<void> _addPlayer(String name) async {
    try {
      final player = Player(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        stats: PlayerStats(),
      );
      await _playerService.addPlayer(player);
      await _loadPlayers();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Fehler beim Hinzufügen: $e')),
        );
      }
    }
  }

  void _showAddPlayerDialog() {
    showDialog(
      context: context,
      builder: (context) => AddPlayerDialog(onAdd: _addPlayer),
    );
  }

  Future<void> _pickAvatar(Player player) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
      );

      if (image != null) {
        final playerId = player.id;
        if (playerId == null) return;

        final updatedPlayer = Player(
          id: playerId,
          name: player.name,
          stats: player.stats,
          avatarPath: image.path,
        );
        await _playerService.updatePlayer(updatedPlayer);
        await _loadPlayers();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Fehler beim Avatar-Upload: $e')),
        );
      }
    }
  }

  Future<void> _deletePlayer(String? id) async {
    if (id == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Spieler löschen'),
        content: const Text('Wirklich löschen?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Abbrechen'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _playerService.deletePlayer(id);
        await _loadPlayers();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Fehler beim Löschen: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = PlatformUtils.isMobileLayout(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Spielerverwaltung'),
        backgroundColor: const Color(0xFF1A2C42),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildBody(isMobile),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddPlayerDialog,
        backgroundColor: const Color(0xFF4A6FA5),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildBody(bool isMobile) {
    if (_players.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 80, color: Colors.white30),
            SizedBox(height: 16),
            Text(
              'Keine Spieler vorhanden',
              style: TextStyle(color: Colors.white54, fontSize: 18),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      itemCount: _players.length,
      itemBuilder: (context, index) {
        final player = _players[index];
        return _PlayerCard(
          player: player,
          onAvatarTap: () => _pickAvatar(player),
          onDelete: () => _deletePlayer(player.id),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PlayerStatsScreen(player: player),
              ),
            );
          },
        );
      },
    );
  }
}

class _PlayerCard extends StatelessWidget {
  final Player player;
  final VoidCallback onAvatarTap;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  const _PlayerCard({
    required this.player,
    required this.onAvatarTap,
    required this.onDelete,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final totalGames = player.stats.x01GamesPlayed +
        player.stats.cricketGamesPlayed +
        player.stats.rpgGamesPlayed;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: GestureDetector(
          onTap: onAvatarTap,
          child: _buildAvatar(),
        ),
        title: Text(
          player.name,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text('$totalGames Spiele'),
        trailing: IconButton(
          icon: const Icon(Icons.delete, color: Colors.red),
          onPressed: onDelete,
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _buildAvatar() {
    final avatarPath = player.avatarPath;
    
    if (avatarPath != null) {
      return CircleAvatar(
        radius: 28,
        backgroundImage: FileImage(File(avatarPath)),
      );
    }

    return CircleAvatar(
      radius: 28,
      backgroundColor: const Color(0xFF4A6FA5),
      child: Text(
        player.name[0].toUpperCase(),
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class AddPlayerDialog extends StatefulWidget {
  final Future<void> Function(String) onAdd;

  const AddPlayerDialog({Key? key, required this.onAdd}) : super(key: key);

  @override
  State<AddPlayerDialog> createState() => _AddPlayerDialogState();
}

class _AddPlayerDialogState extends State<AddPlayerDialog> {
  final _controller = TextEditingController();
  bool _isAdding = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleAdd() async {
    if (_controller.text.isEmpty) return;

    setState(() {
      _isAdding = true;
    });

    try {
      await widget.onAdd(_controller.text);
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isAdding = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Fehler: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Neuer Spieler'),
      content: TextField(
        controller: _controller,
        decoration: const InputDecoration(
          labelText: 'Name',
          border: OutlineInputBorder(),
        ),
        autofocus: true,
        enabled: !_isAdding,
        onSubmitted: (_) => _handleAdd(),
      ),
      actions: [
        TextButton(
          onPressed: _isAdding ? null : () => Navigator.pop(context),
          child: const Text('Abbrechen'),
        ),
        ElevatedButton(
          onPressed: _isAdding ? null : _handleAdd,
          child: _isAdding
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Hinzufügen'),
        ),
      ],
    );
  }
}
