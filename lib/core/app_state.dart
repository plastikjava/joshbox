import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../games/zottel_island/models/zot_save.dart';
import 'app_theme.dart';

class LevelProgress {
  final int stars;
  final int highScore;

  const LevelProgress({this.stars = 0, this.highScore = 0});

  Map<String, dynamic> toJson() => {'s': stars, 'h': highScore};

  factory LevelProgress.fromJson(Map<String, dynamic> json) => LevelProgress(
        stars: _readInt(json, 's').clamp(0, 3),
        highScore: _readInt(json, 'h'),
      );
}

// Tolerant readers: a damaged field falls back to its default instead of
// making the whole save unreadable.
T _read<T>(Map<String, dynamic> data, String key, T fallback) {
  final v = data[key];
  return v is T ? v : fallback;
}

int _readInt(Map<String, dynamic> data, String key) {
  final v = data[key];
  return v is num && v.isFinite ? v.toInt() : 0;
}

Iterable<String> _readStrings(Map<String, dynamic> data, String key) =>
    _read<List<dynamic>>(data, key, const []).whereType<String>();

Map<String, dynamic>? _decodeSave(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  try {
    final data = jsonDecode(raw);
    return data is Map<String, dynamic> ? data : null;
  } on FormatException {
    return null;
  }
}

class AppState extends ChangeNotifier {
  static const _storageKey = 'joshbox_save_v1';

  /// Copy of the last save that could be read at app start.
  static const _backupKey = 'joshbox_save_v1_backup';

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

  final Map<int, LevelProgress> _dashProgress = {};
  int _dashEndlessHighScore = 0;
  DashSkinId _selectedDashSkin = DashSkinId.rexi;
  final Set<String> _unlockedDashSkins = {'rexi'};

  final Map<int, LevelProgress> _monsterProgress = {};
  MonsterSkinId _selectedMonsterSkin = MonsterSkinId.fluffy;
  final Set<String> _unlockedMonsterSkins = {'fluffy'};

  final Map<BalloonDifficulty, Map<int, LevelProgress>> _balloonProgress = {
    for (final d in BalloonDifficulty.values) d: {},
  };
  BalloonDifficulty _balloonDifficulty = BalloonDifficulty.easy;
  int _balloonGems = 0;
  final Map<String, int> _balloonUpgrades = {}; // steps bought with gems

  /// Friends, berries and victories of Zottel Insel. Call [saveZottel] after a change.
  final ZotSave zottel = ZotSave();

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

  DashSkinId get selectedDashSkin => _selectedDashSkin;
  Set<String> get unlockedDashSkins => Set.unmodifiable(_unlockedDashSkins);
  int get dashEndlessHighScore => _dashEndlessHighScore;

  MonsterSkinId get selectedMonsterSkin => _selectedMonsterSkin;
  Set<String> get unlockedMonsterSkins => Set.unmodifiable(_unlockedMonsterSkins);

  bool get soundEnabled => _soundEnabled;
  bool get hapticsEnabled => _hapticsEnabled;
  int get playTimerMinutes => _playTimerMinutes;
  bool get timerExpired => _timerExpired;
  int get sessionSeconds => _sessionSeconds;

  int get totalCandyStars => _candyProgress.values.fold(0, (a, b) => a + b.stars);
  int get totalBreakerStars => _breakerProgress.values.fold(0, (a, b) => a + b.stars);
  int get totalMeowStars => _meowProgress.values.fold(0, (a, b) => a + b.stars);
  int get totalBlockStars => _blockProgress.values.fold(0, (a, b) => a + b.stars);
  int get totalDashStars => _dashProgress.values.fold(0, (a, b) => a + b.stars);
  int get totalMonsterStars => _monsterProgress.values.fold(0, (a, b) => a + b.stars);
  int get totalBalloonStars => BalloonDifficulty.values.fold(0, (a, d) => a + balloonStars(d));
  int balloonStars(BalloonDifficulty d) => _balloonProgress[d]!.values.fold(0, (a, b) => a + b.stars);
  int get totalEarnedStars =>
      totalCandyStars +
      totalBreakerStars +
      totalMeowStars +
      totalBlockStars +
      totalDashStars +
      totalMonsterStars +
      totalBalloonStars +
      zottel.stars;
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
    if (_allLevelsUnlocked) return 50;
    var maxDone = 0;
    for (final e in _breakerProgress.entries) {
      if (e.value.stars > 0 && e.key > maxDone) maxDone = e.key;
    }
    return (maxDone + 1).clamp(1, 50);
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

  int get dashHighestUnlocked {
    if (_allLevelsUnlocked) return 20;
    var maxDone = 0;
    for (final e in _dashProgress.entries) {
      if (e.value.stars > 0 && e.key > maxDone) maxDone = e.key;
    }
    return (maxDone + 1).clamp(1, 20);
  }

  int get monsterHighestUnlocked {
    if (_allLevelsUnlocked) return 30;
    var maxDone = 0;
    for (final e in _monsterProgress.entries) {
      if (e.value.stars > 0 && e.key > maxDone) maxDone = e.key;
    }
    return (maxDone + 1).clamp(1, 30);
  }

  /// The furthest level on any difficulty, which decides about the heroes.
  int get balloonHighestUnlocked =>
      BalloonDifficulty.values.map(balloonHighestOf).reduce((a, b) => a > b ? a : b);

  /// Harder modes open after this many levels of the one before.
  static const int balloonLevelsForNext = 12;

  bool balloonDifficultyUnlocked(BalloonDifficulty d) =>
      d == BalloonDifficulty.easy ||
      balloonHighestOf(BalloonDifficulty.values[d.index - 1]) > balloonLevelsForNext;

  BalloonDifficulty get balloonDifficulty =>
      balloonDifficultyUnlocked(_balloonDifficulty) ? _balloonDifficulty : BalloonDifficulty.easy;

  int balloonHighestOf(BalloonDifficulty d) {
    if (_allLevelsUnlocked) return 24;
    var maxDone = 0;
    for (final e in _balloonProgress[d]!.entries) {
      if (e.value.stars > 0 && e.key > maxDone) maxDone = e.key;
    }
    return (maxDone + 1).clamp(1, 24);
  }

  int get balloonGems => _balloonGems;

  /// How many steps of a permanent upgrade were bought.
  int balloonUpgrade(String id) => _balloonUpgrades[id] ?? 0;

  LevelProgress balloonLevelProgress(int level, [BalloonDifficulty d = BalloonDifficulty.easy]) =>
      _balloonProgress[d]![level] ?? const LevelProgress();

  LevelProgress monsterLevelProgress(int level) =>
      _monsterProgress[level] ?? const LevelProgress();

  LevelProgress candyLevelProgress(int level) =>
      _candyProgress[level] ?? const LevelProgress();

  LevelProgress breakerLevelProgress(int level) =>
      _breakerProgress[level] ?? const LevelProgress();

  LevelProgress meowLevelProgress(int level) =>
      _meowProgress[level] ?? const LevelProgress();

  LevelProgress blockLevelProgress(int level) =>
      _blockProgress[level] ?? const LevelProgress();

  LevelProgress dashLevelProgress(int level) =>
      _dashProgress[level] ?? const LevelProgress();

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_storageKey);
    var data = _decodeSave(raw);
    if (data != null) {
      await _prefs?.setString(_backupKey, raw!);
    } else {
      data = _decodeSave(_prefs?.getString(_backupKey));
    }
    if (data != null) _load(data);
    _startSessionTimer();
  }

  void _load(Map<String, dynamic> data) {
    _spentStars = _readInt(data, 'spentStars');
    _selectedAvatar = AvatarId.fromId(_read(data, 'avatar', 'astronaut'));
    _unlockedAvatars.addAll(_readStrings(data, 'unlockedAvatars'));

    _selectedCandyTheme = CandyThemeId.fromId(_read(data, 'candyTheme', 'sweets'));
    _unlockedCandyThemes.addAll(_readStrings(data, 'unlockedCandyThemes'));
    _candyEndlessHighScore = _readInt(data, 'candyEndlessHigh');
    _loadProgress(data, 'candyProgress', _candyProgress);

    _selectedBreakerSkin = BreakerSkinId.fromId(_read(data, 'breakerSkin', 'neonCyan'));
    _unlockedBreakerSkins.addAll(_readStrings(data, 'unlockedBreakerSkins'));
    _breakerDifficulty = BreakerDifficulty.fromId(_read(data, 'breakerDiff', 'easy'));
    _loadProgress(data, 'breakerProgress', _breakerProgress);

    _selectedMeowSkin = MeowSkinId.fromId(_read(data, 'meowSkin', 'calico'));
    _unlockedMeowSkins.addAll(_readStrings(data, 'unlockedMeowSkins'));
    _meowAutoX = _read(data, 'meowAutoX', true);
    _loadProgress(data, 'meowProgress', _meowProgress);

    _selectedBlockSkin = BlockSkinId.fromId(_read(data, 'blockSkin', 'neonCube'));
    _unlockedBlockSkins.addAll(_readStrings(data, 'unlockedBlockSkins'));
    _blockClassicHighScore = _readInt(data, 'blockClassicHigh');
    _loadProgress(data, 'blockProgress', _blockProgress);

    _selectedDashSkin = DashSkinId.fromId(_read(data, 'dashSkin', 'rexi'));
    _unlockedDashSkins.addAll(_readStrings(data, 'unlockedDashSkins'));
    _dashEndlessHighScore = _readInt(data, 'dashEndlessHigh');
    _loadProgress(data, 'dashProgress', _dashProgress);

    _selectedMonsterSkin = MonsterSkinId.fromId(_read(data, 'monsterSkin', 'fluffy'));
    _unlockedMonsterSkins.addAll(_readStrings(data, 'unlockedMonsterSkins'));
    _loadProgress(data, 'monsterProgress', _monsterProgress);

    for (final d in BalloonDifficulty.values) {
      _loadProgress(data, _balloonKey(d), _balloonProgress[d]!);
    }
    _balloonDifficulty = BalloonDifficulty.fromId(_read(data, 'balloonDiff', 'easy'));
    _balloonGems = _readInt(data, 'balloonGems');
    zottel.load(data['zottel']);
    final upgrades = _read<Map<String, dynamic>>(data, 'balloonUpgrades', const {});
    for (final id in upgrades.keys) {
      _balloonUpgrades[id] = _readInt(upgrades, id);
    }

    _allLevelsUnlocked = _read(data, 'allUnlocked', false);
    _soundEnabled = _read(data, 'sound', true);
    _hapticsEnabled = _read(data, 'haptics', true);
    _playTimerMinutes = _readInt(data, 'playTimer');
  }

  void _loadProgress(Map<String, dynamic> data, String key, Map<int, LevelProgress> target) {
    _read<Map<String, dynamic>>(data, key, const {}).forEach((k, v) {
      final level = int.tryParse(k);
      if (level != null && v is Map<String, dynamic>) {
        target[level] = LevelProgress.fromJson(v);
      }
    });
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

  /// Easy keeps the key from before there were difficulties.
  static String _balloonKey(BalloonDifficulty d) =>
      d == BalloonDifficulty.easy ? 'balloonProgress' : 'balloonProgress_${d.id}';

  void setBalloonDifficulty(BalloonDifficulty d) {
    if (!balloonDifficultyUnlocked(d)) return;
    _balloonDifficulty = d;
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

  int recordDashResult(int level, int stars, int score) {
    final prev = _dashProgress[level] ?? const LevelProgress();
    final gained = (stars - prev.stars).clamp(0, 3);
    final newStars = stars > prev.stars ? stars : prev.stars;
    final newScore = score > prev.highScore ? score : prev.highScore;
    _dashProgress[level] = LevelProgress(stars: newStars, highScore: newScore);
    _save();
    notifyListeners();
    return gained;
  }

  void recordDashEndlessScore(int score) {
    if (score > _dashEndlessHighScore) {
      _dashEndlessHighScore = score;
      _save();
      notifyListeners();
    }
  }

  int recordMonsterResult(int level, int stars, int score) {
    final prev = _monsterProgress[level] ?? const LevelProgress();
    final gained = (stars - prev.stars).clamp(0, 3);
    final newStars = stars > prev.stars ? stars : prev.stars;
    final newScore = score > prev.highScore ? score : prev.highScore;
    _monsterProgress[level] = LevelProgress(stars: newStars, highScore: newScore);
    _save();
    notifyListeners();
    return gained;
  }

  /// Saves a won or lost level (0 stars) together with the gems earned in it.
  void saveZottel() {
    _save();
    notifyListeners();
  }

  void recordBalloonResult(int level, int stars, int score, int gems, [BalloonDifficulty d = BalloonDifficulty.easy]) {
    final prev = balloonLevelProgress(level, d);
    _balloonProgress[d]![level] = LevelProgress(
      stars: stars > prev.stars ? stars : prev.stars,
      highScore: score > prev.highScore ? score : prev.highScore,
    );
    _balloonGems += gems;
    _save();
    notifyListeners();
  }

  bool buyBalloonUpgrade(String id, int gems) {
    if (_balloonGems < gems) return false;
    _balloonGems -= gems;
    _balloonUpgrades[id] = balloonUpgrade(id) + 1;
    _save();
    notifyListeners();
    return true;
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

  bool buyOrSelectDashSkin(DashSkinId skin) {
    if (_unlockedDashSkins.contains(skin.id)) {
      _selectedDashSkin = skin;
      _save();
      notifyListeners();
      return true;
    }
    if (availableStars < skin.cost) return false;
    _spentStars += skin.cost;
    _unlockedDashSkins.add(skin.id);
    _selectedDashSkin = skin;
    _save();
    notifyListeners();
    return true;
  }

  bool buyOrSelectMonsterSkin(MonsterSkinId skin) {
    if (!_unlockedMonsterSkins.contains(skin.id)) {
      if (availableStars < skin.cost) return false;
      _spentStars += skin.cost;
      _unlockedMonsterSkins.add(skin.id);
    }
    _selectedMonsterSkin = skin;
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
    for (final d in DashSkinId.values) {
      _unlockedDashSkins.add(d.id);
    }
    for (final m in MonsterSkinId.values) {
      _unlockedMonsterSkins.add(m.id);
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
    _selectedDashSkin = DashSkinId.rexi;
    _unlockedDashSkins
      ..clear()
      ..add('rexi');
    _selectedMonsterSkin = MonsterSkinId.fluffy;
    _unlockedMonsterSkins
      ..clear()
      ..add('fluffy');
    _monsterProgress.clear();
    for (final progress in _balloonProgress.values) {
      progress.clear();
    }
    _balloonDifficulty = BalloonDifficulty.easy;
    _balloonGems = 0;
    _balloonUpgrades.clear();
    zottel.clear();
    _dashProgress.clear();
    _dashEndlessHighScore = 0;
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

    final dp = <String, dynamic>{};
    _dashProgress.forEach((k, v) => dp['$k'] = v.toJson());

    final mbp = <String, dynamic>{};
    _monsterProgress.forEach((k, v) => mbp['$k'] = v.toJson());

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
      'dashSkin': _selectedDashSkin.id,
      'unlockedDashSkins': _unlockedDashSkins.toList(),
      'dashEndlessHigh': _dashEndlessHighScore,
      'monsterSkin': _selectedMonsterSkin.id,
      'unlockedMonsterSkins': _unlockedMonsterSkins.toList(),
      'allUnlocked': _allLevelsUnlocked,
      'sound': _soundEnabled,
      'haptics': _hapticsEnabled,
      'playTimer': _playTimerMinutes,
      'candyProgress': cp,
      'breakerProgress': bp,
      'meowProgress': mp,
      'blockProgress': blp,
      'dashProgress': dp,
      'monsterProgress': mbp,
      for (final d in BalloonDifficulty.values)
        _balloonKey(d): {for (final e in _balloonProgress[d]!.entries) '${e.key}': e.value.toJson()},
      'balloonDiff': _balloonDifficulty.id,
      'balloonGems': _balloonGems,
      'balloonUpgrades': _balloonUpgrades,
      'zottel': zottel.toJson(),
    };
    _prefs?.setString(_storageKey, jsonEncode(data));
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    super.dispose();
  }
}
