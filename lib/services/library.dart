import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/diary.dart';
import '../models/look.dart';
import '../models/story.dart';
import '../models/volume.dart';
import 'look_images.dart';
import 'page_pictures.dart';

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
    _settings = _readSettings();
    _diaries = _loadDiaries();
    _recordsRawAtStart = _store.read(_recordsKey);
    _records = [
      for (final record in _load(_recordsKey, DailyRecord.fromJson))
        _namePhotos(
          record.diaryId == null ? record.inDiary(_legacyDiaryId) : record,
        ),
    ];
    _readLegacyPhotos();
    _drafts = _load(_draftsKey, CallDraft.fromJson);
    lookImagesReady = _loadLookImages();
    migrated = _migrate();
  }

  static const _recordsKey = 'records.v1';
  static const _draftsKey = 'drafts.v1';
  // 예전 그림책의 ‘글 보기’ 값(기록 ID 목록). 스위치는 없어졌고, 모든 기록 삭제 때만 비운다.
  static const _legacyTextHiddenKey = 'pictureBook.textHidden.v1';
  static const _settingsKey = 'diary.settings.v1';
  static const _soundKey = 'app.sound.v1';

  /// 예전 사진 자리(날짜마다 한 장, localStorage base64). 읽어서 IndexedDB 로 옮긴 뒤 비운다.
  static const _photoPrefix = 'journal.photo.v1.';

  /// 꾸미기 사진 스티커(IndexedDB, 2026-12-11 사용자 결정: 개수 제한 없음).
  static const _photoStorePrefix = 'photo:';
  static const _gardenKey = 'garden.volume.v1';
  static const _lookKey = 'app.look.v1';
  static const _todayPictureKey = 'app.todayPicture.v1';

  /// 다이어리 목록(2026-12-10, 여러 다이어리 지원 1단계). `{"version": 1, "diaries": [...]}`.
  static const _diariesKey = 'diaries.v1';
  static const diariesVersion = 1;

  /// 다이어리 책의 기본 이름(2026-12-04 사용자 요청: 일지·그림을 한 권의 다이어리로 합쳤다).
  static const defaultDiaryLabel = '다이어리';
  static const maxDrafts = 10;

  final KeyValueStore _store;

  /// false 면 앱을 닫을 때 사라지는 저장소를 쓰는 중이다.
  final bool persistent;

  late List<DailyRecord> _records;
  late List<CallDraft> _drafts;
  late Map<String, Object?> _settings;
  late List<Diary> _diaries;

  /// [_diaries] 가 저장소에 이미 있던 것인지. 없었으면 마이그레이션 때 처음 쓴다.
  bool _diariesStored = false;

  /// 앱을 열 때 읽은 기록 원본. 마이그레이션은 이 원본이 그대로일 때만 다시 쓴다.
  String? _recordsRawAtStart;

  /// 읽다가 망가진 항목을 만난 저장 키. 이런 키는 마이그레이션이 다시 쓰지 않는다.
  final _damagedKeys = <String>{};

  /// 기존 데이터를 다이어리 구조로 옮기는 일이 끝났을 때 끝난다. 실패해도 오류를 내지 않고,
  /// 옮기지 못한 기록은 읽을 때 기본 다이어리로 본다. 다음에 앱을 열면 다시 시도한다.
  late final Future<void> migrated;

  /// 기기의 지금 시각. 권의 완성은 이 시각의 현지 날짜로 정한다.
  final DateTime Function() now;

  /// 설정에서 바꾼 기본 다이어리의 이름. 내부 식별자는 바뀌지 않는다.
  /// 예전에 정한 일지·그림 이름은 저장소에 그대로 남겨 두지만 더는 보이지 않는다.
  String get diaryLabel => labelOf(_defaultDiary);

  /// 다이어리의 보이는 이름. 비어 있으면 기본 이름이다.
  static String labelOf(Diary diary) =>
      diary.name.trim().isEmpty ? defaultDiaryLabel : diary.name.trim();

  // ── 다이어리 ──

  /// 모든 다이어리. 저장된 순서 그대로다.
  List<Diary> get diaries => List.unmodifiable(_diaries);

  /// 기존 기록을 담은 기본 다이어리의 ID. 아직 다이어리를 고를 수 없는 화면은 모두 이 다이어리를 쓴다.
  String get defaultDiaryId => _defaultDiary.id;

  Diary get _defaultDiary {
    for (final diary in _diaries) {
      if (diary.id == Diary.defaultId) return diary;
    }
    return _diaries.first;
  }

  /// 다이어리 ID 가 없던 예전 기록이 들어갈 다이어리.
  String get _legacyDiaryId => _defaultDiary.id;

  Diary? diaryById(String id) {
    for (final diary in _diaries) {
      if (diary.id == id) return diary;
    }
    return null;
  }

  /// 빈 다이어리를 목록 맨 아래에 하나 더 만든다. 저장하지 못하면 null.
  Future<Diary?> createDiary({String name = ''}) async {
    var id = 'diary_${now().microsecondsSinceEpoch}';
    while (diaryById(id) != null) {
      id = '${id}_1';
    }
    // 새 다이어리는 비어 있고 챕터는 꺼진 채로 시작한다(2026-12-10 사용자 결정).
    final diary = Diary(
      id: id,
      name: name.trim(),
      chapter: const {'enabled': false},
    );
    final ok = await _writeDiaries([..._diaries, diary]);
    return ok ? diary : null;
  }

  /// 다이어리 이름을 바꾼다. 내부 ID 와 기록 연결은 그대로다.
  Future<bool> renameDiary(String id, String name) =>
      _updateDiary(id, (d) => d.copyWith(name: name.trim()));

  /// 다이어리와 그 안의 기록·기록 사진·이 다이어리에 저장하려던 만들다 만 페이지를 지운다
  /// (2026-12-10 사용자 결정, 되돌릴 수 없음). 마지막 하나는 지우지 않는다.
  /// 기록을 먼저 지우고 목록에서 뺀다. 목록에서 빼지 못하면 빈 다이어리로 남는다.
  Future<bool> deleteDiary(String id) async {
    if (diaryById(id) == null || _diaries.length <= 1) return false;
    final gone = [
      for (final r in _records)
        if (r.diaryId == id) r,
    ];
    if (gone.isNotEmpty) {
      final kept = await _replaceRecords([
        for (final r in _records)
          if (r.diaryId != id) r,
      ]);
      if (!kept) return false;
      for (final record in gone) {
        await _forgetLegacyPhoto(record.id);
      }
    }
    if (_drafts.any((d) => d.diaryId == id)) {
      if (!await _replaceDrafts([
        for (final d in _drafts)
          if (d.diaryId != id) d,
      ])) {
        return false;
      }
    }
    return _writeDiaries([
      for (final d in _diaries)
        if (d.id != id) d,
    ]);
  }

  Future<bool> _updateDiary(String id, Diary Function(Diary) change) =>
      _writeDiaries([
        for (final diary in _diaries) diary.id == id ? change(diary) : diary,
      ]);

  Future<bool> _writeDiaries(List<Diary> next) async {
    final ok = await _store.write(_diariesKey, _encodeDiaries(next));
    if (ok) {
      _diaries = next;
      _diariesStored = true;
      notifyListeners();
    }
    return ok;
  }

  static String _encodeDiaries(List<Diary> diaries) => jsonEncode({
    'version': diariesVersion,
    'diaries': [for (final d in diaries) d.toJson()],
  });

  /// 저장된 다이어리 목록을 읽는다. 없으면(예전 사용자·새 사용자) 기본 다이어리 하나를 만든다.
  /// 기본 다이어리에는 예전 설정의 다이어리 이름과 예전 `garden.volume.v1` 의 챕터 정보를
  /// 그대로 옮긴다. 원래 키는 지우지 않는다.
  List<Diary> _loadDiaries() {
    final raw = _store.read(_diariesKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = [
          for (final item in ((jsonDecode(raw) as Map)['diaries'] as List))
            ?Diary.fromJson(item),
        ];
        if (list.isNotEmpty) {
          _diariesStored = true;
          return list;
        }
      } catch (e) {
        debugPrint('다이어리 목록을 읽지 못했어요: $e');
      }
      // 읽지 못한 원본은 덮어쓰기 전에 따로 남긴다. 기본 다이어리는 같은 고정 ID 라
      // 기존 기록은 그대로 기본 다이어리에 보인다.
      _store.write('$_diariesKey.unreadable', raw);
      _damagedKeys.add(_diariesKey);
    }
    final name = _settings['diary'];
    return [
      Diary(
        id: Diary.defaultId,
        name: name is String ? name.trim() : '',
        chapter: _readGarden(),
      ),
    ];
  }

  /// 다이어리 ID 가 없는 예전 기록을 기본 다이어리에 잇는다. 몇 번을 다시 해도 결과가 같다:
  /// 다이어리는 고정 ID 로 하나만 만들고, 이미 다이어리 ID 가 있는 기록은 건드리지 않는다.
  /// 기록 원본(JSON)에 `diaryId` 만 더해 쓰므로 다른 내용은 한 글자도 바뀌지 않는다.
  /// 저장은 키마다 통째로 되거나 안 되므로, 중간에 실패해도 원래 기록은 그대로 남는다.
  Future<void> _migrate() async {
    try {
      if (!_diariesStored && !_damagedKeys.contains(_diariesKey)) {
        if (await _store.write(_diariesKey, _encodeDiaries(_diaries))) {
          _diariesStored = true;
        }
      }
      // 읽지 못한 항목이 있으면 다시 쓰지 않는다(그 항목이 사라지지 않게).
      if (_damagedKeys.contains(_recordsKey)) return;
      final raw = _store.read(_recordsKey);
      if (raw == null || raw.isEmpty) return;
      // 그사이 새로 저장했으면 그 저장이 이미 diaryId 를 담아 썼으므로 건드리지 않는다.
      if (raw != _recordsRawAtStart) return;
      final items = jsonDecode(raw) as List;
      var changed = false;
      final next = [
        for (final item in items)
          if (item is Map && item['diaryId'] is! String)
            (() {
              changed = true;
              return {...item, 'diaryId': _legacyDiaryId};
            })()
          else
            item,
      ];
      if (changed) await _store.write(_recordsKey, jsonEncode(next));
    } catch (e) {
      debugPrint('기록을 다이어리로 옮기지 못했어요: $e');
    }
  }

  /// 일지에 사용자의 원문만 보여 줄지(기본), AI 정리글을 보여 줄지. 보기 설정일 뿐 글은 그대로다.
  bool get journalShowsOriginal => _settings['journalSource'] != 'ai';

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
      if (key.startsWith(_photoStorePrefix)) {
        _photoCache[key.substring(_photoStorePrefix.length)] = value;
        changed = true;
        continue;
      }
      if (key.startsWith(_picturePrefix)) {
        PagePictures.put(key.substring(_picturePrefix.length), value);
        changed = true;
        continue;
      }
      final slot = LookSlot.fromKey(key);
      if (slot == null) continue;
      final image = await LookImage.decode(value);
      if (image == null) continue;
      _lookImageCache[slot] = image;
      changed = true;
    }
    if (changed) notifyListeners();
    // 지난번에 만들고 쓰지 않은 AI 그림을 치운다. 불러오기를 기다리게 하지 않는다.
    unawaited(_sweepPictures());
    // 옮길 예전 사진이 없으면 기다리지 않는다.
    if (_photoCache.keys.any((id) => id.startsWith('legacy_'))) {
      await _moveLegacyPhotos();
    }
    unawaited(_sweepPhotos());
  }

  // ── 꾸미기 사진 스티커(2026-12-11 사용자 결정) ──

  /// 이 기기에 둔 사진(이름 → 바이트). IndexedDB 를 다 읽기 전에는 예전 사진만 있다.
  final _photoCache = <String, Uint8List>{};

  /// 꾸미기에서 붙였지만 아직 기록에 저장하지 않은 사진. 저장 전에는 치우지 않는다.
  final _freshPhotos = <String>{};

  /// 예전 기록의 이름 없는 사진(날짜마다 한 장)이 쓰는 이름.
  static String legacyPhotoId(String recordId) => 'legacy_$recordId';

  /// 예전 사진에 이름을 붙인다. 저장된 원본은 꾸미기에서 다시 저장할 때 바뀐다.
  static DailyRecord _namePhotos(DailyRecord record) {
    final id = legacyPhotoId(record.id);
    final page = record.pageDecor?.namingPhotos(id);
    final journal = record.journal.namingPhotos(id);
    final picture = record.pictureDecor.namingPhotos(id);
    if (identical(page, record.pageDecor) &&
        identical(journal, record.journal) &&
        identical(picture, record.pictureDecor)) {
      return record;
    }
    return record.copyWith(
      pageDecor: page,
      journal: journal,
      pictureDecor: picture,
    );
  }

  /// 기록에 붙은 사진 이름들(예전 글 쪽·그림 꾸밈 포함).
  static Iterable<String> _photoIdsOf(DailyRecord record) => {
    for (final layout in [
      ?record.pageDecor,
      record.journal,
      record.pictureDecor,
    ])
      for (final p in layout.photos) ?p.id,
  };

  /// 예전 자리(localStorage)에 남은 사진을 먼저 읽어 둔다. IndexedDB 로 옮기기 전에도 보인다.
  void _readLegacyPhotos() {
    for (final record in _records) {
      final raw = _store.read('$_photoPrefix${record.id}');
      if (raw == null || raw.isEmpty) continue;
      try {
        _photoCache[legacyPhotoId(record.id)] = base64Decode(raw);
      } on FormatException {
        continue;
      }
    }
  }

  /// 예전 사진을 IndexedDB 로 옮기고, 옮긴 것만 예전 자리에서 비운다.
  /// 옮기지 못하면 예전 자리에 그대로 두고 다음에 다시 시도한다.
  Future<void> _moveLegacyPhotos() async {
    for (final record in [..._records]) {
      final key = '$_photoPrefix${record.id}';
      final raw = _store.read(key);
      if (raw == null || raw.isEmpty) continue;
      final id = legacyPhotoId(record.id);
      final bytes = _photoCache[id];
      if (bytes == null) continue;
      if (!await _lookImages.write('$_photoStorePrefix$id', bytes)) continue;
      await _store.write(key, '');
    }
  }

  /// 한 기록에 붙은 사진들(이름 → 바이트). 아직 읽지 못한 사진은 빠진다.
  Map<String, Uint8List> photosFor(DailyRecord record) => {
    for (final id in _photoIdsOf(record)) id: ?_photoCache[id],
  };

  /// 이름으로 사진 하나. 꾸미기 화면이 새로 붙인 사진을 보여 줄 때 쓴다.
  Uint8List? photoById(String id) => _photoCache[id];

  /// 꾸미기 사진 한 장을 이 브라우저(IndexedDB)에 둔다. 서버로 보내지 않고 암호화하지 않는다.
  /// 저장 공간이 모자라거나 저장하지 못하면 null. 기록에는 돌려준 이름만 적는다.
  Future<String?> savePhoto(Uint8List bytes) async {
    if (bytes.isEmpty || bytes.length > maxLookImageBytes) return null;
    final id = 'ph_${now().microsecondsSinceEpoch}';
    _freshPhotos.add(id);
    if (!await _lookImages.write('$_photoStorePrefix$id', bytes)) {
      _freshPhotos.remove(id);
      return null;
    }
    _photoCache[id] = bytes;
    return id;
  }

  /// 꾸미기를 저장하거나 버린 뒤, 어느 기록에도 붙지 않은 새 사진을 치운다.
  Future<void> forgetFreshPhotos() async {
    _freshPhotos.clear();
    await _sweepPhotos();
  }

  /// 어느 기록에도 붙지 않은 사진을 지운다. 기록을 읽지 못했으면 아무것도 지우지 않는다.
  Future<void> _sweepPhotos() async {
    if (_damagedKeys.contains(_recordsKey)) return;
    final used = {for (final r in _records) ..._photoIdsOf(r)};
    for (final id in _photoCache.keys.toList()) {
      if (used.contains(id) || _freshPhotos.contains(id)) continue;
      if (await _lookImages.write('$_photoStorePrefix$id', null)) {
        _photoCache.remove(id);
      }
    }
  }

  // ── AI 그림(2026-12-11 사용자 결정) ──

  static const _picturePrefix = 'picture:';

  /// 기록이나 만들다 만 페이지에 아직 붙이지 않은, 이번에 만든 그림. 붙이기 전에 치우지 않는다.
  final _freshPictures = <String>{};

  /// AI 그림을 이 브라우저의 그림 저장소(IndexedDB)에 둔다. 밖으로 보내지 않고 암호화하지 않는다.
  /// 저장하지 못하면 null. 기록에는 돌려준 이름([StoryPage.imageId])만 적는다.
  Future<String?> savePicture(Uint8List bytes) async {
    if (bytes.isEmpty || bytes.length > maxLookImageBytes) return null;
    final id = 'pic_${now().microsecondsSinceEpoch}';
    _freshPictures.add(id);
    if (!await _lookImages.write('$_picturePrefix$id', bytes)) {
      _freshPictures.remove(id);
      return null;
    }
    PagePictures.put(id, bytes);
    return id;
  }

  /// 만들었지만 쓰지 않기로 한 그림을 지운다(기록에 붙어 있으면 지우지 않는다).
  Future<void> discardPicture(String id) async {
    _freshPictures.remove(id);
    await _sweepPictures();
  }

  /// 어느 기록·만들다 만 페이지에도 붙지 않은 그림을 지운다. 한 기록에는 그림 한 장만 남는다.
  Future<void> _sweepPictures() async {
    final used = {
      for (final r in _records) ?r.page.imageId,
      for (final d in _drafts) ?d.page?.imageId,
    };
    _freshPictures.removeAll(used);
    for (final id in PagePictures.ids) {
      if (used.contains(id) || _freshPictures.contains(id)) continue;
      if (await _lookImages.write('$_picturePrefix$id', null)) {
        PagePictures.remove(id);
      }
    }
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
  /// 이름은 기본 다이어리에 저장하고(예전 설정의 이름 값은 지우지 않는다), 글 보기는 앱 전체 설정이다.
  Future<bool> saveSettings({
    required String diaryLabel,
    required bool journalShowsOriginal,
    String? diaryId,
  }) async {
    final named = await renameDiary(diaryId ?? defaultDiaryId, diaryLabel);
    final next = {
      ..._settings,
      'journalSource': journalShowsOriginal ? 'original' : 'ai',
    };
    final ok = await _store.write(_settingsKey, jsonEncode(next));
    if (ok) {
      _settings = next;
      notifyListeners();
    }
    return named && ok;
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

  // ── 챕터(다이어리마다 따로) ──

  /// 한 다이어리의 챕터(시작일·완성 기준·장식). 설정은 고른 다이어리의 것을 쓴다.
  DiaryChapter chapterOf(String diaryId) => DiaryChapter._(this, diaryId);

  /// 오프닝 정원 장식이 따르는 다이어리의 챕터. 아래 getter 들은 모두 이 다이어리 기준이다.
  DiaryChapter get _gate => chapterOf(gateDiaryId);

  DiaryVolume? get volume => _gate.volume;
  bool get chaptersOn => _gate.on;
  DiaryVolume? get activeVolume => _gate.activeVolume;
  Future<bool> setChaptersOn(bool on) => _gate.setOn(on);
  VolumePeriod? get nextPeriod => _gate.nextPeriod;
  List<DiaryVolume> get finishedVolumes => _gate.finishedVolumes;
  Set<String> decoratedDates([DiaryVolume? of]) => _gate.decoratedDates(of);
  bool get volumeComplete => _gate.complete;
  Set<String> get gateShown => _gate.shown;
  Future<bool> setGateShown(Set<String> dates) => _gate.setShown(dates);
  Future<bool> startFirstVolume(DateTime start) => _gate.startFirst(start);
  Future<bool> setVolumeStart(DateTime start) => _gate.setStart(start);
  DateTime? get earliestVolumeStart => _gate.earliestStart;
  Future<bool> setNextPeriod(VolumePeriod period) =>
      _gate.setNextPeriod(period);
  Future<bool> startNextVolume() => _gate.startNext();

  /// 다이어리의 챕터 정보를 바꾼다. 예전 `garden.volume.v1` 키는 더 쓰지 않고 남겨 둔다.
  Future<bool> _writeChapter(String diaryId, Map<String, Object?> next) =>
      _updateDiary(diaryId, (d) => d.copyWith(chapter: next));

  // ── 대화창과 오프닝이 따르는 다이어리 ──

  static const _chatDiaryKey = 'app.chatDiary.v1';
  static const _gateDiaryKey = 'app.gateDiary.v1';

  /// 대화창에서 마지막으로 고른 다이어리(2026-12-10 사용자 결정). 고른 적이 없거나 지워졌으면 기본 다이어리.
  String get chatDiaryId {
    final id = _store.read(_chatDiaryKey);
    return id != null && diaryById(id) != null ? id : defaultDiaryId;
  }

  Future<bool> setChatDiary(String id) async {
    if (diaryById(id) == null) return false;
    final ok = await _store.write(_chatDiaryKey, id);
    if (ok) notifyListeners();
    return ok;
  }

  /// 오프닝 정원 장식이 따르는 다이어리(설정에서 고름, 대화창 선택과 별개). 고른 적이 없으면 기본 다이어리.
  /// 고른 다이어리가 지워졌으면 저장값은 그대로 두고 기본 다이어리를 대신 보여 준다([gateDiaryMissing]).
  String get gateDiaryId {
    final id = _store.read(_gateDiaryKey);
    return id != null && diaryById(id) != null ? id : defaultDiaryId;
  }

  /// 설정에서 고른 오프닝 다이어리가 지워져 기본 다이어리를 대신 보여 주는 중인지.
  bool get gateDiaryMissing {
    final id = _store.read(_gateDiaryKey);
    return id != null && id.isNotEmpty && diaryById(id) == null;
  }

  Future<bool> setGateDiary(String id) async {
    if (diaryById(id) == null) return false;
    final ok = await _store.write(_gateDiaryKey, id);
    if (ok) notifyListeners();
    return ok;
  }

  /// 마이그레이션 전의 챕터 정보. 기본 다이어리를 처음 만들 때만 읽는다.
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

  /// 기본 다이어리의 기록. 날짜가 빠른 것부터. 기록하지 않은 날은 페이지가 없다.
  /// 아직 다이어리를 고르는 화면이 없어 기존 화면은 모두 기본 다이어리를 본다.
  List<DailyRecord> get records => recordsIn(defaultDiaryId);

  /// 한 다이어리의 기록. 날짜가 빠른 것부터.
  List<DailyRecord> recordsIn(String diaryId) => List.unmodifiable(
    [
      for (final r in _records)
        if (r.diaryId == diaryId) r,
    ]..sort((a, b) => a.date.compareTo(b.date)),
  );

  /// 최근에 시작한 통화부터.
  List<CallDraft> get drafts => List.unmodifiable(
    [..._drafts]..sort((a, b) => b.startedAt.compareTo(a.startedAt)),
  );

  /// 기록 ID 는 다이어리와 상관없이 하나뿐이다(대화마다 새로 만든다).
  DailyRecord? recordById(String id) {
    for (final record in _records) {
      if (record.id == id) return record;
    }
    return null;
  }

  /// 한 다이어리에서 이 날짜의 기록. [diaryId] 를 주지 않으면 기본 다이어리에서 찾는다.
  DailyRecord? recordOn(DateTime date, {String? diaryId}) {
    final diary = diaryId ?? defaultDiaryId;
    for (final record in _records) {
      if (record.diaryId == diary && dateKey(record.date) == dateKey(date)) {
        return record;
      }
    }
    return null;
  }

  /// 같은 다이어리 안에서는 날짜당 하나의 기록만 둔다. 다른 기록을 같은 날짜에 저장해 기존 내용을
  /// 덮지 않는다. 다른 다이어리에는 같은 날짜의 기록이 있어도 된다.
  /// 다이어리가 정해지지 않은 기록은, 이미 있는 같은 기록의 다이어리나 기본 다이어리에 넣는다.
  /// 없는 다이어리에는 저장하지 않는다.
  Future<bool> save(DailyRecord record) {
    final diaryId =
        record.diaryId ?? recordById(record.id)?.diaryId ?? defaultDiaryId;
    if (diaryById(diaryId) == null) return Future.value(false);
    final placed = record.diaryId == diaryId ? record : record.inDiary(diaryId);
    final duplicateDate = _records.any(
      (current) =>
          current.id != placed.id &&
          current.diaryId == diaryId &&
          dateKey(current.date) == dateKey(placed.date),
    );
    if (duplicateDate) return Future.value(false);

    return _replaceRecords([
      for (final current in _records)
        if (current.id != placed.id) current,
      placed,
    ]);
  }

  /// 기록을 지운다. 그 기록에만 붙어 있던 사진도 함께 지운다.
  Future<bool> delete(String id) async {
    await _forgetLegacyPhoto(id);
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
    // 기록에 붙은 AI 그림도 함께 지운다(기록을 비우면 치워진다).
    _freshPictures.clear();
    _freshPhotos.clear();
    for (final record in _records) {
      await _forgetLegacyPhoto(record.id);
    }
    final drafts = await _replaceDrafts([]);
    final records = await _replaceRecords([]);
    if (_store.read(_legacyTextHiddenKey) != null) {
      await _store.write(_legacyTextHiddenKey, '');
    }
    // 장식은 기록에서 세므로 함께 사라진다. 다이어리 목록과 다이어리별 시작일·기준은 그대로 둔다.
    final garden = await _writeDiaries([
      for (final d in _diaries)
        d.chapter.isEmpty
            ? d
            : d.copyWith(chapter: {...d.chapter, 'shown': <String>[]}),
    ]);
    // 읽지 못해 따로 보관했던 원본도 지운다.
    var backups = true;
    for (final key in [_recordsKey, _draftsKey]) {
      if (_store.read('$key.unreadable') != null) {
        backups = await _store.write('$key.unreadable', '') && backups;
      }
    }
    return drafts && records && garden && backups;
  }

  /// 예전 자리(localStorage)에 남은 그 기록의 사진을 비운다.
  Future<void> _forgetLegacyPhoto(String recordId) async {
    final key = '$_photoPrefix$recordId';
    final raw = _store.read(key);
    if (raw != null && raw.isNotEmpty) await _store.write(key, '');
  }

  Future<bool> _replaceRecords(List<DailyRecord> records) async {
    final next = [for (final r in records) _namePhotos(r)];
    final ok = await _store.write(
      _recordsKey,
      jsonEncode([for (final r in next) r.toJson()]),
    );
    if (ok) {
      _records = next;
      notifyListeners();
      unawaited(_sweepPictures());
      // 지운 기록에만 붙어 있던 사진도 치운다.
      unawaited(_sweepPhotos());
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
      unawaited(_sweepPictures());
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
    if (damaged) {
      _store.write('$key.unreadable', raw);
      _damagedKeys.add(key);
    }
    return items;
  }
}

/// 한 다이어리의 챕터: 시작일, 한 권 완성 기준, 보관한 권, 정원문 장식.
/// 계산 규칙은 예전 그대로이고(2026-12-04·12-10 사용자 결정), 다이어리마다 따로 저장할 뿐이다.
class DiaryChapter {
  DiaryChapter._(this._library, this.diaryId);

  final Library _library;
  final String diaryId;

  Map<String, Object?> get _data =>
      _library.diaryById(diaryId)?.chapter ?? const {};

  Future<bool> _write(Map<String, Object?> next) =>
      _library._writeChapter(diaryId, next);

  /// 저장해 둔 지금 권. 시작일을 고르기 전에는 없다(임의로 정하지 않는다).
  /// 챕터를 꺼 두어도 지우지 않고 남겨 두므로, 장식·완성에는 [activeVolume] 을 쓴다.
  DiaryVolume? get volume => DiaryVolume.fromJson(_data['current']);

  /// 챕터(시작일·완성 기준·정원문 장식)를 켜 두었는지. 고른 적이 없으면 시작일을 정해 둔 다이어리는 켜짐.
  /// 새로 만든 다이어리는 꺼진 채로 시작한다(2026-12-10 사용자 결정).
  bool get on => switch (_data['enabled']) {
    final bool on => on,
    _ => volume != null,
  };

  /// 장식과 완성을 셀 권. 챕터를 껐으면 없다. 껐다 켜면 전에 정한 시작일로 이어진다.
  DiaryVolume? get activeVolume => on ? volume : null;

  /// 챕터를 켜거나 끈다. 시작일·권 번호·보관한 권은 지우지 않는다.
  Future<bool> setOn(bool value) => _write({..._data, 'enabled': value});

  /// 사용자가 직접 고른 완성 기준. 고르기 전에는 없다(기본값을 두지 않는다, 2026-12-11 사용자 결정).
  VolumePeriod? get chosenPeriod => VolumePeriod.fromKey(_data['next']);

  /// 다음 챕터부터 쓸 완성 기준. 지금 챕터에는 적용하지 않는다.
  /// 고르지 않았으면 지금 챕터의 기준을 이어 쓰고, 챕터가 아직 없으면 없다.
  VolumePeriod? get nextPeriod => chosenPeriod ?? volume?.period;

  /// 완성해 보관한 권. 오래된 것부터.
  List<DiaryVolume> get finishedVolumes => [
    for (final item in (_data['finished'] as List?) ?? const [])
      ?DiaryVolume.fromJson(item),
  ];

  /// [activeVolume] 기간 안에 이 다이어리의 기록이 있는 날짜들. 같은 날짜는 한 번만 센다.
  /// 기록에서 바로 세므로 기록을 지우면 그 날짜의 장식도 함께 사라진다.
  Set<String> decoratedDates([DiaryVolume? of]) {
    final target = of ?? activeVolume;
    if (target == null) return {};
    return {
      for (final record in _library.recordsIn(diaryId))
        if (target.contains(record.date)) dateKey(record.date),
    };
  }

  /// 지금 권이 기기 날짜로 완성됐는지. 챕터를 껐으면 완성도 세지 않는다.
  bool get complete => activeVolume?.isCompleteOn(_library.now()) ?? false;

  /// 정원문에서 이미 자라는 모습을 보여 준 날짜들. 새로 생긴 장식만 자라는 모습으로 보인다.
  Set<String> get shown => {
    ...((_data['shown'] as List?) ?? const []).whereType<String>(),
  };

  Future<bool> setShown(Set<String> dates) =>
      _write({..._data, 'shown': dates.toList()..sort()});

  /// 첫 챕터를 사용자가 고른 날짜와 기준으로 시작한다. 기준을 고르지 않았으면 시작하지 않는다
  /// (30일 같은 기본값을 두지 않는다, 2026-12-11 사용자 결정). 이미 챕터가 있으면 바꾸지 않는다.
  Future<bool> startFirst(DateTime start) async {
    final period = chosenPeriod;
    if (volume != null || period == null) return false;
    final first = DiaryVolume(number: 1, start: start, period: period);
    return _write({..._data, 'current': first.toJson(), 'shown': <String>[]});
  }

  /// 지금 권의 시작일을 바꾼다. 미래 날짜나, 보관한 앞 권이 끝나기 전 날짜는 받지 않는다.
  Future<bool> setStart(DateTime start) async {
    final current = volume;
    if (current == null) return false;
    final day = dateOnly(start);
    if (day.isAfter(dateOnly(_library.now()))) return false;
    if (earliestStart case final earliest? when day.isBefore(earliest)) {
      return false;
    }
    final next = DiaryVolume(
      number: current.number,
      start: day,
      period: current.period,
    );
    return _write({..._data, 'current': next.toJson()});
  }

  /// 지금 권 시작일로 고를 수 있는 가장 이른 날. 보관한 앞 권이 끝나는 날이다.
  DateTime? get earliestStart {
    final finished = finishedVolumes;
    return finished.isEmpty ? null : finished.last.end;
  }

  /// 고른 기준을 저장한다. 다음 권부터 적용되고 지금 권의 기간은 바꾸지 않는다.
  Future<bool> setNextPeriod(VolumePeriod period) =>
      _write({..._data, 'next': period.key});

  /// 완성한 권을 보관하고, 오늘 시작하는 새 권으로 넘어간다. 정원문은 장식 없는 철문으로 돌아간다.
  Future<bool> startNext() async {
    final current = volume;
    if (current == null || !current.isCompleteOn(_library.now())) return false;
    final next = DiaryVolume(
      number: current.number + 1,
      start: _library.now(),
      period: nextPeriod ?? current.period,
    );
    return _write({
      ..._data,
      'current': next.toJson(),
      'finished': [
        ...((_data['finished'] as List?) ?? const []),
        current.toJson(),
      ],
      'shown': <String>[],
    });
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
