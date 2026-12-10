import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/look.dart';
import '../models/story.dart';
import '../models/volume.dart';
import 'look_images.dart';

/// 기기에 글자를 저장하는 최소한의 기능. 테스트와 저장할 수 없는 환경에서는 메모리를 쓴다.
abstract interface class KeyValueStore {
  String? read(String key);

  /// 저장하지 못하면 false.
  Future<bool> write(String key, String value);
}

class PrefsStore implements KeyValueStore {
  PrefsStore(this._prefs);

  static Future<PrefsStore> open() async =>
      PrefsStore(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  @override
  String? read(String key) => _prefs.getString(key);

  @override
  Future<bool> write(String key, String value) async {
    try {
      return await _prefs.setString(key, value);
    } on Exception catch (e) {
      debugPrint('저장하지 못했어요: $e');
      return false;
    }
  }
}

class MemoryStore implements KeyValueStore {
  final values = <String, String>{};

  /// 저장 실패를 흉내 낸다.
  bool failWrites = false;

  @override
  String? read(String key) => values[key];

  @override
  Future<bool> write(String key, String value) async {
    if (failWrites) return false;
    values[key] = value;
    return true;
  }
}

/// 저장한 페이지, 만들다 만 통화, 보기 설정. 두 책은 여기의 같은 기록을 본다.
class Library extends ChangeNotifier {
  Library(
    this._store, {
    this.persistent = true,
    DateTime Function()? clock,
    LookImageStore? lookImages,
  }) : now = clock ?? DateTime.now,
       _lookImages = lookImages ?? MemoryLookImages() {
    _records = _load(_recordsKey, DailyRecord.fromJson);
    _drafts = _load(_draftsKey, CallDraft.fromJson);
    _settings = _readSettings();
    _garden = _readGarden();
    lookImagesReady = _loadLookImages();
  }

  static const _recordsKey = 'records.v1';
  static const _draftsKey = 'drafts.v1';
  // 예전 그림책의 ‘글 보기’ 값(기록 ID 목록). 스위치는 없어졌고, 모든 기록 삭제 때만 비운다.
  static const _legacyTextHiddenKey = 'pictureBook.textHidden.v1';
  static const _settingsKey = 'diary.settings.v1';
  static const _soundKey = 'app.sound.v1';
  static const _photoPrefix = 'journal.photo.v1.';
  static const _gardenKey = 'garden.volume.v1';
  static const _lookKey = 'app.look.v1';
  static const _todayPictureKey = 'app.todayPicture.v1';

  /// 다이어리 책의 기본 이름(2026-12-04 사용자 요청: 일지·그림을 한 권의 다이어리로 합쳤다).
  static const defaultDiaryLabel = '다이어리';
  static const maxDrafts = 10;

  final KeyValueStore _store;

  /// false 면 앱을 닫을 때 사라지는 저장소를 쓰는 중이다.
  final bool persistent;

  late List<DailyRecord> _records;
  late List<CallDraft> _drafts;
  late Map<String, Object?> _settings;
  late Map<String, Object?> _garden;

  /// 기기의 지금 시각. 권의 완성은 이 시각의 현지 날짜로 정한다.
  final DateTime Function() now;

  /// 설정에서 바꾼 다이어리의 이름. 내부 식별자는 바뀌지 않는다.
  /// 예전에 정한 일지·그림 이름은 저장소에 그대로 남겨 두지만 더는 보이지 않는다.
  String get diaryLabel => _label('diary', defaultDiaryLabel);

  /// 일지에 사용자의 원문만 보여 줄지(기본), AI 정리글을 보여 줄지. 보기 설정일 뿐 글은 그대로다.
  bool get journalShowsOriginal => _settings['journalSource'] != 'ai';

  String _label(String key, String fallback) {
    final value = _settings[key];
    return value is String && value.trim().isNotEmpty ? value.trim() : fallback;
  }

  /// 설정에서 고른 다이어리 커버, 대화창 배경, 캐릭터. 고른 적이 없으면 처음 모습이다.
  BookKind get diaryCover => BookKind.fromKey(_look['cover']);
  ChatSky get chatSky => ChatSky.fromKey(_look['sky']);
  Companion get companion => Companion.fromKey(_look['companion']);

  Map<String, Object?> get _look {
    try {
      final raw = _store.read(_lookKey);
      if (raw == null || raw.isEmpty) return const {};
      return (jsonDecode(raw) as Map).cast<String, Object?>();
    } catch (_) {
      return const {};
    }
  }

  /// 고른 겉모습을 바로 이 브라우저에 저장한다. 기록은 건드리지 않는다.
  Future<bool> setLook({
    BookKind? cover,
    ChatSky? sky,
    Companion? companion,
  }) async {
    final next = {
      'cover': (cover ?? diaryCover).key,
      'sky': (sky ?? chatSky).key,
      'companion': (companion ?? this.companion).key,
    };
    final ok = await _store.write(_lookKey, jsonEncode(next));
    if (ok) notifyListeners();
    return ok;
  }

  // ── 설정에서 올린 겉모습 사진 ──

  /// 올린 사진 한 장이 이 크기를 넘으면 받지 않는다.
  static const maxLookImageBytes = 8 * 1024 * 1024;

  final LookImageStore _lookImages;
  final _lookImageCache = <LookSlot, LookImage>{};

  /// 저장된 겉모습 사진을 다 읽었을 때 끝난다.
  late final Future<void> lookImagesReady;

  /// 이 자리에 올린 사진. 없으면 null 이고 고른 기본 모양을 쓴다.
  LookImage? lookImage(LookSlot slot) => _lookImageCache[slot];

  Future<void> _loadLookImages() async {
    final saved = await _lookImages.readAll();
    var changed = false;
    for (final MapEntry(:key, :value) in saved.entries) {
      final slot = LookSlot.fromKey(key);
      if (slot == null) continue;
      final image = await LookImage.decode(value);
      if (image == null) continue;
      _lookImageCache[slot] = image;
      changed = true;
    }
    if (changed) notifyListeners();
  }

  /// 사진을 이 자리에 둔다. 읽을 수 없거나 너무 큰 사진, 저장하지 못한 경우 false.
  /// 사진은 이 브라우저(IndexedDB)에만 저장하고 밖으로 보내지 않는다.
  Future<bool> setLookImage(LookSlot slot, Uint8List bytes) async {
    if (bytes.isEmpty || bytes.length > maxLookImageBytes) return false;
    final image = await LookImage.decode(bytes);
    if (image == null) return false;
    if (!await _lookImages.write(slot.key, bytes)) return false;
    _lookImageCache[slot] = image;
    notifyListeners();
    return true;
  }

  /// 올린 사진을 지우고 기본 모양으로 돌아간다.
  Future<bool> clearLookImage(LookSlot slot) async {
    if (!_lookImageCache.containsKey(slot)) return true;
    if (!await _lookImages.write(slot.key, null)) return false;
    _lookImageCache.remove(slot);
    notifyListeners();
    return true;
  }

  /// 효과음을 켜 두었는지. 고른 적이 없으면 켜져 있다(사용자 결정, 2026-12-03).
  bool get soundEnabled => _store.read(_soundKey) != 'off';

  /// 효과음 켜기/끄기를 이 브라우저에 저장한다. 앱을 다시 열어도 유지된다.
  Future<bool> setSoundEnabled(bool on) =>
      _store.write(_soundKey, on ? 'on' : 'off');

  /// 오늘의 페이지에서 새 그림을 만들지(2026-12-10 사용자 요청). 고른 적이 없으면 지금까지처럼 만든다.
  /// 끄더라도 저장된 그림은 그대로 보이고, 다이어리에서 그림을 만들거나 버릴 수 있다.
  bool get todayPictureOn => _store.read(_todayPictureKey) != 'off';

  /// 이 브라우저에 바로 저장한다. 새로고침해도 유지된다.
  Future<bool> setTodayPictureOn(bool on) async {
    final ok = await _store.write(_todayPictureKey, on ? 'on' : 'off');
    if (ok) notifyListeners();
    return ok;
  }

  /// 다이어리 설정을 저장한다. 이름을 비우면 기본 이름으로 돌아간다.
  Future<bool> saveSettings({
    required String diaryLabel,
    required bool journalShowsOriginal,
  }) async {
    final next = {
      ..._settings,
      'diary': diaryLabel.trim(),
      'journalSource': journalShowsOriginal ? 'original' : 'ai',
    };
    final ok = await _store.write(_settingsKey, jsonEncode(next));
    if (ok) {
      _settings = next;
      notifyListeners();
    }
    return ok;
  }

  Map<String, Object?> _readSettings() {
    try {
      final raw = _store.read(_settingsKey);
      if (raw == null || raw.isEmpty) return {};
      return (jsonDecode(raw) as Map).cast<String, Object?>();
    } catch (e) {
      debugPrint('다이어리 설정을 읽지 못했어요: $e');
      return {};
    }
  }

  /// 저장해 둔 지금 권. 시작일을 고르기 전에는 없다(임의로 정하지 않는다).
  /// 챕터를 꺼 두어도 지우지 않고 남겨 두므로, 장식·완성에는 [activeVolume] 을 쓴다.
  DiaryVolume? get volume => DiaryVolume.fromJson(_garden['current']);

  /// 설정에서 챕터(시작일·완성 기준·정원문 장식)를 켜 두었는지(2026-12-10 사용자 요청).
  /// 고른 적이 없으면 시작일을 정해 둔 사람은 켜짐, 아니면 꺼짐이다(사용자 결정).
  bool get chaptersOn => switch (_garden['enabled']) {
    final bool on => on,
    _ => volume != null,
  };

  /// 장식과 완성을 셀 권. 챕터를 껐으면 없다. 껐다 켜면 전에 정한 시작일로 이어진다(사용자 결정).
  DiaryVolume? get activeVolume => chaptersOn ? volume : null;

  /// 챕터를 켜거나 끈다. 시작일·권 번호·보관한 권은 지우지 않는다.
  Future<bool> setChaptersOn(bool on) =>
      _writeGarden({..._garden, 'enabled': on});

  /// 다음 권부터 쓸 '한 권 완성 기준'. 지금 권에는 적용하지 않는다.
  VolumePeriod get nextPeriod =>
      VolumePeriod.fromKey(_garden['next']) ?? VolumePeriod.first;

  /// 완성해 보관한 권. 오래된 것부터.
  List<DiaryVolume> get finishedVolumes => [
    for (final item in (_garden['finished'] as List?) ?? const [])
      ?DiaryVolume.fromJson(item),
  ];

  /// [activeVolume] 기간 안에 기록이 있는 날짜들. 같은 날짜는 한 번만 센다.
  /// 기록에서 바로 세므로 기록을 지우면 그 날짜의 장식도 함께 사라진다.
  Set<String> decoratedDates([DiaryVolume? of]) {
    final target = of ?? activeVolume;
    if (target == null) return {};
    return {
      for (final record in _records)
        if (target.contains(record.date)) dateKey(record.date),
    };
  }

  /// 지금 권이 기기 날짜로 완성됐는지. 챕터를 껐으면 완성도 세지 않는다.
  bool get volumeComplete => activeVolume?.isCompleteOn(now()) ?? false;

  /// 정원문에서 이미 자라는 모습을 보여 준 날짜들. 새로 생긴 장식만 자라는 모습으로 보인다.
  Set<String> get gateShown => {
    ...((_garden['shown'] as List?) ?? const []).whereType<String>(),
  };

  Future<bool> setGateShown(Set<String> dates) =>
      _writeGarden({..._garden, 'shown': dates.toList()..sort()});

  /// 첫 권을 사용자가 고른 날짜로 시작한다. 첫 권의 기준은 설정에서 고른 기준이고,
  /// 고른 적이 없으면 30일이다(사용자 결정, 2026-12-04). 이미 권이 있으면 바꾸지 않는다.
  Future<bool> startFirstVolume(DateTime start) async {
    if (volume != null) return false;
    final first = DiaryVolume(number: 1, start: start, period: nextPeriod);
    return _writeGarden({
      ..._garden,
      'current': first.toJson(),
      'shown': <String>[],
    });
  }

  /// 지금 권의 시작일을 바꾼다(2026-12-04 사용자 요청). 미래 날짜나, 보관한 앞 권이 끝나기 전
  /// 날짜는 받지 않는다. 기록은 그대로이고, 이 권에 드는 날짜만 다시 센다.
  Future<bool> setVolumeStart(DateTime start) async {
    final current = volume;
    if (current == null) return false;
    final day = dateOnly(start);
    if (day.isAfter(dateOnly(now()))) return false;
    if (earliestVolumeStart case final earliest? when day.isBefore(earliest)) {
      return false;
    }
    final next = DiaryVolume(
      number: current.number,
      start: day,
      period: current.period,
    );
    return _writeGarden({..._garden, 'current': next.toJson()});
  }

  /// 지금 권 시작일로 고를 수 있는 가장 이른 날. 보관한 앞 권이 끝나는 날이다.
  DateTime? get earliestVolumeStart {
    final finished = finishedVolumes;
    return finished.isEmpty ? null : finished.last.end;
  }

  /// 설정에서 고른 기준을 저장한다. 다음 권부터 적용되고 지금 권의 기간은 바꾸지 않는다
  /// (2026-12-10 사용자 결정: 지금 권 기준 바꾸기는 없앴다).
  Future<bool> setNextPeriod(VolumePeriod period) =>
      _writeGarden({..._garden, 'next': period.key});

  /// 완성한 권을 보관하고, 오늘 시작하는 새 권으로 넘어간다. 정원문은 장식 없는 철문으로 돌아간다.
  Future<bool> startNextVolume() async {
    final current = volume;
    if (current == null || !current.isCompleteOn(now())) return false;
    final next = DiaryVolume(
      number: current.number + 1,
      start: now(),
      period: nextPeriod,
    );
    return _writeGarden({
      ..._garden,
      'current': next.toJson(),
      'finished': [
        ...((_garden['finished'] as List?) ?? const []),
        current.toJson(),
      ],
      'shown': <String>[],
    });
  }

  Future<bool> _writeGarden(Map<String, Object?> next) async {
    final ok = await _store.write(_gardenKey, jsonEncode(next));
    if (ok) {
      _garden = next;
      notifyListeners();
    }
    return ok;
  }

  Map<String, Object?> _readGarden() {
    try {
      final raw = _store.read(_gardenKey);
      if (raw == null || raw.isEmpty) return {};
      return (jsonDecode(raw) as Map).cast<String, Object?>();
    } catch (e) {
      debugPrint('다이어리 권 정보를 읽지 못했어요: $e');
      return {};
    }
  }

  /// 날짜(기록)마다 하나인 일지 사진. 이 기기에만 있고 서버로 보내지 않는다.
  Uint8List? photoFor(String recordId) {
    final raw = _store.read('$_photoPrefix$recordId');
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } on FormatException {
      return null;
    }
  }

  /// 사진을 바꾸거나(bytes) 뺀다(null). 하루 한 장이라 새 사진은 이전 사진을 대신한다.
  Future<bool> setPhoto(String recordId, Uint8List? bytes) async {
    final ok = await _store.write(
      '$_photoPrefix$recordId',
      bytes == null ? '' : base64Encode(bytes),
    );
    if (ok) notifyListeners();
    return ok;
  }

  /// 날짜가 빠른 것부터. 기록하지 않은 날은 페이지가 없다.
  List<DailyRecord> get records => List.unmodifiable(
    [..._records]..sort((a, b) => a.date.compareTo(b.date)),
  );

  /// 최근에 시작한 통화부터.
  List<CallDraft> get drafts => List.unmodifiable(
    [..._drafts]..sort((a, b) => b.startedAt.compareTo(a.startedAt)),
  );

  DailyRecord? recordById(String id) {
    for (final record in _records) {
      if (record.id == id) return record;
    }
    return null;
  }

  DailyRecord? recordOn(DateTime date) {
    for (final record in _records) {
      if (dateKey(record.date) == dateKey(date)) return record;
    }
    return null;
  }

  /// 날짜당 하나의 기록만 둔다. 다른 기록을 같은 날짜에 저장해 기존 내용을 덮지 않는다.
  Future<bool> save(DailyRecord record) {
    final duplicateDate = _records.any(
      (current) =>
          current.id != record.id &&
          dateKey(current.date) == dateKey(record.date),
    );
    if (duplicateDate) return Future.value(false);

    return _replaceRecords([
      for (final current in _records)
        if (current.id != record.id) current,
      record,
    ]);
  }

  /// 기록을 지운다. 그 기록에만 붙어 있던 사진도 함께 지운다.
  Future<bool> delete(String id) async {
    if (photoFor(id) != null) await _store.write('$_photoPrefix$id', '');
    return _replaceRecords([
      for (final r in _records)
        if (r.id != id) r,
    ]);
  }

  Future<bool> saveDraft(CallDraft draft) {
    final next = [
      draft,
      for (final d in drafts)
        if (d.sessionId != draft.sessionId) d,
    ];
    return _replaceDrafts(next.take(maxDrafts).toList());
  }

  Future<bool> removeDraft(String sessionId) => _replaceDrafts([
    for (final d in _drafts)
      if (d.sessionId != sessionId) d,
  ]);

  /// 저장한 페이지와 보관 중인 대화를 모두 지운다.
  Future<bool> deleteEverything() async {
    for (final record in _records) {
      if (photoFor(record.id) != null) {
        await _store.write('$_photoPrefix${record.id}', '');
      }
    }
    final drafts = await _replaceDrafts([]);
    final records = await _replaceRecords([]);
    if (_store.read(_legacyTextHiddenKey) != null) {
      await _store.write(_legacyTextHiddenKey, '');
    }
    // 장식은 기록에서 세므로 함께 사라진다. 권의 시작일·기준은 그대로 둔다.
    final garden = await _writeGarden({..._garden, 'shown': <String>[]});
    // 읽지 못해 따로 보관했던 원본도 지운다.
    var backups = true;
    for (final key in [_recordsKey, _draftsKey]) {
      if (_store.read('$key.unreadable') != null) {
        backups = await _store.write('$key.unreadable', '') && backups;
      }
    }
    return drafts && records && garden && backups;
  }

  Future<bool> _replaceRecords(List<DailyRecord> next) async {
    final ok = await _store.write(
      _recordsKey,
      jsonEncode([for (final r in next) r.toJson()]),
    );
    if (ok) {
      _records = next;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> _replaceDrafts(List<CallDraft> next) async {
    final ok = await _store.write(
      _draftsKey,
      jsonEncode([for (final d in next) d.toJson()]),
    );
    if (ok) {
      _drafts = next;
      notifyListeners();
    }
    return ok;
  }

  /// 읽지 못하는 항목은 건너뛰되, 덮어쓰기 전에 원본을 따로 남겨 둔다.
  List<T> _load<T>(String key, T Function(Map<String, dynamic>) parse) {
    final raw = _store.read(key);
    if (raw == null || raw.isEmpty) return [];
    final items = <T>[];
    var damaged = false;
    try {
      for (final item in jsonDecode(raw) as List) {
        try {
          items.add(parse(item as Map<String, dynamic>));
        } catch (e) {
          damaged = true;
          debugPrint('$key 의 항목을 읽지 못했어요: $e');
        }
      }
    } catch (e) {
      damaged = true;
      debugPrint('$key 를 읽지 못했어요: $e');
    }
    if (damaged) _store.write('$key.unreadable', raw);
    return items;
  }
}

/// 설정에서 올린 겉모습 사진 한 장과 그 가로세로 비율.
class LookImage {
  const LookImage(this.bytes, this.aspect);

  final Uint8List bytes;

  /// 가로 / 세로.
  final double aspect;

  /// 사진으로 읽을 수 있으면 비율과 함께 돌려준다.
  static Future<LookImage?> decode(Uint8List bytes) async {
    try {
      final codec = await ui
          .instantiateImageCodec(bytes)
          .timeout(const Duration(seconds: 10));
      final frame = await codec.getNextFrame().timeout(
        const Duration(seconds: 10),
      );
      final image = frame.image;
      final aspect = image.width / image.height;
      image.dispose();
      codec.dispose();
      if (!aspect.isFinite || aspect <= 0) return null;
      return LookImage(bytes, aspect);
    } catch (_) {
      return null;
    }
  }
}
