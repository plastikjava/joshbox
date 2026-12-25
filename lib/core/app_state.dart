import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_theme.dart';

class LevelProgress {
  final int stars;
  final int highScore;

  const LevelProgress({this.stars = 0, this.highScore = 0});

  Map<String, dynamic> toJson() => {'s': stars, 'h': highScore};

  factory LevelProgress.fromJson(Map<String, dynamic> json) => LevelProgress(
        stars: (json['s'] as num?)?.toInt().clamp(0, 3) ?? 0,
        highScore: (json['h'] as num?)?.toInt() ?? 0,
      );
}

class AppState extends ChangeNotifier {
  static const _storageKey = 'joshbox_save_v1';

  SharedPreferences? _prefs;
  Timer? _sessionTimer;

  // Cosmetic / economy
  int _spentStars = 0;
  AvatarId _selectedAvatar = AvatarId.astronaut;
  final Set<String> _unlockedAvatars = {'astronaut', 'dino'};

  CandyThemeId _selectedCandyTheme = CandyThemeId.sweets;
  final Set<String> _unlockedCandyThemes = {'sweets'};

  BreakerSkinId _selectedBreakerSkin = BreakerSkinId.neonCyan;
  final Set<String> _unlockedBreakerSkins = {'neonCyan'};

  // Game progress
  final Map<int, LevelProgress> _candyProgress = {};
  int _candyEndlessHighScore = 0;

  final Map<int, LevelProgress> _breakerProgress = {};
  BreakerDifficulty _breakerDifficulty = BreakerDifficulty.easy;

  final Map<int, LevelProgress> _meowProgress = {};
  MeowSkinId _selectedMeowSkin = MeowSkinId.calico;
  final Set<String> _unlockedMeowSkins = {'calico'};
  bool _meowAutoX = true;

  final Map<int, LevelProgress> _blockProgress = {};
  int _blockClassicHighScore = 0;
  BlockSkinId _selectedBlockSkin = BlockSkinId.neonCube;
  final Set<String> _unlockedBlockSkins = {'neonCube'};

  // Unlock-all flag from Parent Zone
  bool _allLevelsUnlocked = false;

  // Settings
  bool _soundEnabled = true;
  bool _hapticsEnabled = true;
  int _playTimerMinutes = 0; // 0 = off

  // Active session time
  int _sessionSeconds = 0;
  bool _timerExpired = false;

  // Getters
  AvatarId get selectedAvatar => _selectedAvatar;
  Set<String> get unlockedAvatars => Set.unmodifiable(_unlockedAvatars);

  CandyThemeId get selectedCandyTheme => _selectedCandyTheme;
  Set<String> get unlockedCandyThemes => Set.unmodifiable(_unlockedCandyThemes);

  BreakerSkinId get selectedBreakerSkin => _selectedBreakerSkin;
  Set<String> get unlockedBreakerSkins => Set.unmodifiable(_unlockedBreakerSkins);

  BreakerDifficulty get breakerDifficulty => _breakerDifficulty;
  int get candyEndlessHighScore => _candyEndlessHighScore;
  bool get allLevelsUnlocked => _allLevelsUnlocked;

  MeowSkinId get selectedMeowSkin => _selectedMeowSkin;
  Set<String> get unlockedMeowSkins => Set.unmodifiable(_unlockedMeowSkins);
  bool get meowAutoX => _meowAutoX;

  BlockSkinId get selectedBlockSkin => _selectedBlockSkin;
  Set<String> get unlockedBlockSkins => Set.unmodifiable(_unlockedBlockSkins);
  int get blockClassicHighScore => _blockClassicHighScore;

  bool get soundEnabled => _soundEnabled;
  bool get hapticsEnabled => _hapticsEnabled;
  int get playTimerMinutes => _playTimerMinutes;
  bool get timerExpired => _timerExpired;
  int get sessionSeconds => _sessionSeconds;

  int get totalCandyStars => _candyProgress.values.fold(0, (a, b) => a + b.stars);
  int get totalBreakerStars => _breakerProgress.values.fold(0, (a, b) => a + b.stars);
  int get totalMeowStars => _meowProgress.values.fold(0, (a, b) => a + b.stars);
  int get totalBlockStars => _blockProgress.values.fold(0, (a, b) => a + b.stars);
  int get totalEarnedStars => totalCandyStars + totalBreakerStars + totalMeowStars + totalBlockStars;
  int get availableStars => (totalEarnedStars - _spentStars).clamp(0, 99999);

  int get candyHighestUnlocked {
    if (_allLevelsUnlocked) return 30;
    var maxDone = 0;
    for (final e in _candyProgress.entries) {
      if (e.value.stars > 0 && e.key > maxDone) maxDone = e.key;
    }
    return (maxDone + 1).clamp(1, 30);
  }

  int get breakerHighestUnlocked {
    if (_allLevelsUnlocked) return 25;
    var maxDone = 0;
    for (final e in _breakerProgress.entries) {
      if (e.value.stars > 0 && e.key > maxDone) maxDone = e.key;
    }
    return (maxDone + 1).clamp(1, 25);
  }

  int get meowHighestUnlocked {
    if (_allLevelsUnlocked) return 30;
    var maxDone = 0;
    for (final e in _meowProgress.entries) {
      if (e.value.stars > 0 && e.key > maxDone) maxDone = e.key;
    }
    return (maxDone + 1).clamp(1, 30);
  }

  int get blockHighestUnlocked {
    if (_allLevelsUnlocked) return 25;
    var maxDone = 0;
    for (final e in _blockProgress.entries) {
      if (e.value.stars > 0 && e.key > maxDone) maxDone = e.key;
    }
    return (maxDone + 1).clamp(1, 25);
  }

  LevelProgress candyLevelProgress(int level) =>
      _candyProgress[level] ?? const LevelProgress();

  LevelProgress breakerLevelProgress(int level) =>
      _breakerProgress[level] ?? const LevelProgress();

  LevelProgress meowLevelProgress(int level) =>
      _meowProgress[level] ?? const LevelProgress();

  LevelProgress blockLevelProgress(int level) =>
      _blockProgress[level] ?? const LevelProgress();

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        _spentStars = (data['spentStars'] as num?)?.toInt() ?? 0;
        _selectedAvatar = AvatarId.fromId(data['avatar'] as String? ?? 'astronaut');
        _unlockedAvatars.addAll(((data['unlockedAvatars'] as List?) ?? const []).cast<String>());

        _selectedCandyTheme = CandyThemeId.fromId(data['candyTheme'] as String? ?? 'sweets');
        _unlockedCandyThemes.addAll(((data['unlockedCandyThemes'] as List?) ?? const []).cast<String>());
        _candyEndlessHighScore = (data['candyEndlessHigh'] as num?)?.toInt() ?? 0;

        _selectedBreakerSkin = BreakerSkinId.fromId(data['breakerSkin'] as String? ?? 'neonCyan');
        _unlockedBreakerSkins.addAll(((data['unlockedBreakerSkins'] as List?) ?? const []).cast<String>());
        _breakerDifficulty = BreakerDifficulty.fromId(data['breakerDiff'] as String? ?? 'easy');

        _allLevelsUnlocked = data['allUnlocked'] as bool? ?? false;
        _soundEnabled = data['sound'] as bool? ?? true;
        _hapticsEnabled = data['haptics'] as bool? ?? true;
        _playTimerMinutes = (data['playTimer'] as num?)?.toInt() ?? 0;

        final cp = data['candyProgress'] as Map<String, dynamic>?;
        if (cp != null) {
          cp.forEach((k, v) {
            final lvl = int.tryParse(k);
            if (lvl != null && v is Map<String, dynamic>) {
              _candyProgress[lvl] = LevelProgress.fromJson(v);
            }
          });
        }

        final bp = data['breakerProgress'] as Map<String, dynamic>?;
        if (bp != null) {
          bp.forEach((k, v) {
            final lvl = int.tryParse(k);
            if (lvl != null && v is Map<String, dynamic>) {
              _breakerProgress[lvl] = LevelProgress.fromJson(v);
            }
          });
        }

        _selectedMeowSkin = MeowSkinId.fromId(data['meowSkin'] as String? ?? 'calico');
        _unlockedMeowSkins.addAll(((data['unlockedMeowSkins'] as List?) ?? const []).cast<String>());
        _meowAutoX = data['meowAutoX'] as bool? ?? true;
        final mp = data['meowProgress'] as Map<String, dynamic>?;
        if (mp != null) {
          mp.forEach((k, v) {
            final lvl = int.tryParse(k);
            if (lvl != null && v is Map<String, dynamic>) {
              _meowProgress[lvl] = LevelProgress.fromJson(v);
            }
          });
        }

        _selectedBlockSkin = BlockSkinId.fromId(data['blockSkin'] as String? ?? 'neonCube');
        _unlockedBlockSkins.addAll(((data['unlockedBlockSkins'] as List?) ?? const []).cast<String>());
        _blockClassicHighScore = (data['blockClassicHigh'] as num?)?.toInt() ?? 0;
        final blp = data['blockProgress'] as Map<String, dynamic>?;
        if (blp != null) {
          blp.forEach((k, v) {
            final lvl = int.tryParse(k);
            if (lvl != null && v is Map<String, dynamic>) {
              _blockProgress[lvl] = LevelProgress.fromJson(v);
            }
          });
        }
      } catch (_) {
        // Corrupt save falls back safely to defaults.
      }
    }
    _startSessionTimer();
  }

  void _startSessionTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (_playTimerMinutes <= 0 || _timerExpired) return;
      _sessionSeconds += 10;
      if (_sessionSeconds >= _playTimerMinutes * 60) {
        _timerExpired = true;
        notifyListeners();
      }
    });
  }

  void restartPlayTimer() {
    _sessionSeconds = 0;
    _timerExpired = false;
    notifyListeners();
  }

  void setSoundEnabled(bool v) {
    _soundEnabled = v;
    _save();
    notifyListeners();
  }

  void setHapticsEnabled(bool v) {
    _hapticsEnabled = v;
    _save();
    notifyListeners();
  }

  void setPlayTimerMinutes(int minutes) {
    _playTimerMinutes = minutes;
    _sessionSeconds = 0;
    _timerExpired = false;
    _save();
    notifyListeners();
  }

  void setBreakerDifficulty(BreakerDifficulty diff) {
    _breakerDifficulty = diff;
    _save();
    notifyListeners();
  }

  void setMeowAutoX(bool v) {
    _meowAutoX = v;
    _save();
    notifyListeners();
  }

  int recordCandyResult(int level, int stars, int score) {
    final prev = _candyProgress[level] ?? const LevelProgress();
    final gained = (stars - prev.stars).clamp(0, 3);
    final newStars = stars > prev.stars ? stars : prev.stars;
    final newScore = score > prev.highScore ? score : prev.highScore;
    _candyProgress[level] = LevelProgress(stars: newStars, highScore: newScore);
    _save();
    notifyListeners();
    return gained;
  }

  void recordCandyEndlessScore(int score) {
    if (score > _candyEndlessHighScore) {
      _candyEndlessHighScore = score;
      _save();
      notifyListeners();
    }
  }

  int recordBreakerResult(int level, int stars, int score) {
    final prev = _breakerProgress[level] ?? const LevelProgress();
    final gained = (stars - prev.stars).clamp(0, 3);
    final newStars = stars > prev.stars ? stars : prev.stars;
    final newScore = score > prev.highScore ? score : prev.highScore;
    _breakerProgress[level] = LevelProgress(stars: newStars, highScore: newScore);
    _save();
    notifyListeners();
    return gained;
  }

  int recordMeowResult(int level, int stars, int score) {
    final prev = _meowProgress[level] ?? const LevelProgress();
    final gained = (stars - prev.stars).clamp(0, 3);
    final newStars = stars > prev.stars ? stars : prev.stars;
    final newScore = score > prev.highScore ? score : prev.highScore;
    _meowProgress[level] = LevelProgress(stars: newStars, highScore: newScore);
    _save();
    notifyListeners();
    return gained;
  }

  int recordBlockAdventureResult(int level, int stars, int score) {
    final prev = _blockProgress[level] ?? const LevelProgress();
    final gained = (stars - prev.stars).clamp(0, 3);
    final newStars = stars > prev.stars ? stars : prev.stars;
    final newScore = score > prev.highScore ? score : prev.highScore;
    _blockProgress[level] = LevelProgress(stars: newStars, highScore: newScore);
    _save();
    notifyListeners();
    return gained;
  }

  void recordBlockClassicScore(int score) {
    if (score > _blockClassicHighScore) {
      _blockClassicHighScore = score;
      _save();
      notifyListeners();
    }
  }

  bool buyOrSelectAvatar(AvatarId avatar) {
    if (_unlockedAvatars.contains(avatar.id)) {
      _selectedAvatar = avatar;
      _save();
      notifyListeners();
      return true;
    }
    if (availableStars < avatar.cost) return false;
    _spentStars += avatar.cost;
    _unlockedAvatars.add(avatar.id);
    _selectedAvatar = avatar;
    _save();
    notifyListeners();
    return true;
  }

  bool buyOrSelectCandyTheme(CandyThemeId theme) {
    if (_unlockedCandyThemes.contains(theme.id)) {
      _selectedCandyTheme = theme;
      _save();
      notifyListeners();
      return true;
    }
    if (availableStars < theme.cost) return false;
    _spentStars += theme.cost;
    _unlockedCandyThemes.add(theme.id);
    _selectedCandyTheme = theme;
    _save();
    notifyListeners();
    return true;
  }

  bool buyOrSelectBreakerSkin(BreakerSkinId skin) {
    if (_unlockedBreakerSkins.contains(skin.id)) {
      _selectedBreakerSkin = skin;
      _save();
      notifyListeners();
      return true;
    }
    if (availableStars < skin.cost) return false;
    _spentStars += skin.cost;
    _unlockedBreakerSkins.add(skin.id);
    _selectedBreakerSkin = skin;
    _save();
    notifyListeners();
    return true;
  }

  bool buyOrSelectMeowSkin(MeowSkinId skin) {
    if (_unlockedMeowSkins.contains(skin.id)) {
      _selectedMeowSkin = skin;
      _save();
      notifyListeners();
      return true;
    }
    if (availableStars < skin.cost) return false;
    _spentStars += skin.cost;
    _unlockedMeowSkins.add(skin.id);
    _selectedMeowSkin = skin;
    _save();
    notifyListeners();
    return true;
  }

  bool buyOrSelectBlockSkin(BlockSkinId skin) {
    if (_unlockedBlockSkins.contains(skin.id)) {
      _selectedBlockSkin = skin;
      _save();
      notifyListeners();
      return true;
    }
    if (availableStars < skin.cost) return false;
    _spentStars += skin.cost;
    _unlockedBlockSkins.add(skin.id);
    _selectedBlockSkin = skin;
    _save();
    notifyListeners();
    return true;
  }

  void unlockAll() {
    _allLevelsUnlocked = true;
    for (final a in AvatarId.values) {
      _unlockedAvatars.add(a.id);
    }
    for (final t in CandyThemeId.values) {
      _unlockedCandyThemes.add(t.id);
    }
    for (final s in BreakerSkinId.values) {
      _unlockedBreakerSkins.add(s.id);
    }
    for (final m in MeowSkinId.values) {
      _unlockedMeowSkins.add(m.id);
    }
    for (final b in BlockSkinId.values) {
      _unlockedBlockSkins.add(b.id);
    }
    _save();
    notifyListeners();
  }

  void resetProgress() {
    _spentStars = 0;
    _selectedAvatar = AvatarId.astronaut;
    _unlockedAvatars
      ..clear()
      ..addAll(['astronaut', 'dino']);
    _selectedCandyTheme = CandyThemeId.sweets;
    _unlockedCandyThemes
      ..clear()
      ..add('sweets');
    _selectedBreakerSkin = BreakerSkinId.neonCyan;
    _unlockedBreakerSkins
      ..clear()
      ..add('neonCyan');
    _selectedMeowSkin = MeowSkinId.calico;
    _unlockedMeowSkins
      ..clear()
      ..add('calico');
    _meowAutoX = true;
    _selectedBlockSkin = BlockSkinId.neonCube;
    _unlockedBlockSkins
      ..clear()
      ..add('neonCube');
    _candyProgress.clear();
    _candyEndlessHighScore = 0;
    _breakerProgress.clear();
    _meowProgress.clear();
    _blockProgress.clear();
    _blockClassicHighScore = 0;
    _allLevelsUnlocked = false;
    _sessionSeconds = 0;
    _timerExpired = false;
    _save();
    notifyListeners();
  }

  void _save() {
    final cp = <String, dynamic>{};
    _candyProgress.forEach((k, v) => cp['$k'] = v.toJson());
    final bp = <String, dynamic>{};
    _breakerProgress.forEach((k, v) => bp['$k'] = v.toJson());
    final mp = <String, dynamic>{};
    _meowProgress.forEach((k, v) => mp['$k'] = v.toJson());
    final blp = <String, dynamic>{};
    _blockProgress.forEach((k, v) => blp['$k'] = v.toJson());

    final data = {
      'spentStars': _spentStars,
      'avatar': _selectedAvatar.id,
      'unlockedAvatars': _unlockedAvatars.toList(),
      'candyTheme': _selectedCandyTheme.id,
      'unlockedCandyThemes': _unlockedCandyThemes.toList(),
      'candyEndlessHigh': _candyEndlessHighScore,
      'breakerSkin': _selectedBreakerSkin.id,
      'unlockedBreakerSkins': _unlockedBreakerSkins.toList(),
      'breakerDiff': _breakerDifficulty.id,
      'meowSkin': _selectedMeowSkin.id,
      'unlockedMeowSkins': _unlockedMeowSkins.toList(),
      'meowAutoX': _meowAutoX,
      'blockSkin': _selectedBlockSkin.id,
      'unlockedBlockSkins': _unlockedBlockSkins.toList(),
      'blockClassicHigh': _blockClassicHighScore,
      'allUnlocked': _allLevelsUnlocked,
      'sound': _soundEnabled,
      'haptics': _hapticsEnabled,
      'playTimer': _playTimerMinutes,
      'candyProgress': cp,
      'breakerProgress': bp,
      'meowProgress': mp,
      'blockProgress': blp,
    };
    _prefs?.setString(_storageKey, jsonEncode(data));
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    super.dispose();
  }
}
