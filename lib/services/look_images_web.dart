import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

import 'look_images.dart';

LookImageStore platformLookImages() => _IndexedDbLookImages();

/// 브라우저 IndexedDB 의 `nightcall` 데이터베이스, `look` 저장 칸.
class _IndexedDbLookImages implements LookImageStore {
  static const _dbName = 'nightcall';
  static const _storeName = 'look';

  Future<JSObject>? _db;

  Future<JSObject> _open() => _db ??= _openFresh().then(
    (db) => db,
    onError: (Object error) {
      // 열지 못했으면 다음에 다시 열어 본다.
      _db = null;
      throw error;
    },
  );

  static bool _hasStore(JSObject db) => (db['objectStoreNames'] as JSObject)
      .callMethod<JSBoolean>('contains'.toJS, _storeName.toJS)
      .toDart;

  /// 데이터베이스를 연다. 같은 이름의 데이터베이스가 사진 칸 없이 이미 있으면(다른 곳에서 먼저
  /// 만든 경우) 판 번호를 하나 올려 다시 열면서 칸을 만든다.
  static Future<JSObject> _openFresh([int? version]) async {
    final factory = globalContext['indexedDB'];
    if (factory == null || factory.isUndefinedOrNull) {
      throw StateError('IndexedDB 를 쓸 수 없어요');
    }
    final done = Completer<JSObject>();
    final request = (factory as JSObject).callMethod<JSObject>(
      'open'.toJS,
      _dbName.toJS,
      (version ?? 1).toJS,
    );
    request['onupgradeneeded'] = ((JSAny? _) {
      final db = request['result'] as JSObject;
      if (!_hasStore(db)) {
        db.callMethod<JSAny?>('createObjectStore'.toJS, _storeName.toJS);
      }
    }).toJS;
    request['onsuccess'] = ((JSAny? _) {
      if (!done.isCompleted) done.complete(request['result'] as JSObject);
    }).toJS;
    request['onerror'] = ((JSAny? event) {
      // 이미 더 높은 판이 있으면 판 번호 없이 지금 판으로 연다.
      (event as JSObject?)?.callMethod<JSAny?>('preventDefault'.toJS);
      if (!done.isCompleted) {
        done.completeError(StateError('IndexedDB 를 열지 못했어요'));
      }
    }).toJS;
    request['onblocked'] = ((JSAny? _) {
      if (!done.isCompleted) {
        done.completeError(StateError('IndexedDB 가 막혀 있어요'));
      }
    }).toJS;
    JSObject db;
    try {
      db = await done.future;
    } on StateError {
      if (version != null) rethrow;
      // 판 번호가 1보다 높은 데이터베이스: 지금 판 그대로 연다.
      db = await _openCurrent(factory);
    }
    if (_hasStore(db)) {
      // 다른 탭이 판을 올리려 하면 이 연결을 닫아 막지 않는다. 다음에 쓸 때 다시 연다.
      db['onversionchange'] = ((JSAny? _) {
        db.callMethod<JSAny?>('close'.toJS);
      }).toJS;
      return db;
    }
    if (version != null) throw StateError('사진 칸을 만들지 못했어요');
    final next = (db['version'] as JSNumber).toDartInt + 1;
    db.callMethod<JSAny?>('close'.toJS);
    return _openFresh(next);
  }

  static Future<JSObject> _openCurrent(JSObject factory) {
    final done = Completer<JSObject>();
    final request = factory.callMethod<JSObject>('open'.toJS, _dbName.toJS);
    request['onsuccess'] = ((JSAny? _) {
      if (!done.isCompleted) done.complete(request['result'] as JSObject);
    }).toJS;
    request['onerror'] = ((JSAny? _) {
      if (!done.isCompleted) {
        done.completeError(StateError('IndexedDB 를 열지 못했어요'));
      }
    }).toJS;
    return done.future;
  }

  JSObject _store(JSObject db, String mode) {
    final tx = db.callMethod<JSObject>(
      'transaction'.toJS,
      _storeName.toJS,
      mode.toJS,
    );
    return tx.callMethod<JSObject>('objectStore'.toJS, _storeName.toJS);
  }

  static Future<JSAny?> _result(JSObject request) {
    final done = Completer<JSAny?>();
    request['onsuccess'] = ((JSAny? _) => done.complete(
      request['result'],
    )).toJS;
    request['onerror'] = ((JSAny? _) {
      if (!done.isCompleted) done.completeError(StateError('IndexedDB 요청 실패'));
    }).toJS;
    return done.future;
  }

  @override
  Future<Map<String, Uint8List>> readAll() async {
    try {
      final store = _store(await _open(), 'readonly');
      final keysRequest = store.callMethod<JSObject>('getAllKeys'.toJS);
      final valuesRequest = store.callMethod<JSObject>('getAll'.toJS);
      final keys = (await _result(keysRequest) as JSArray<JSAny?>).toDart;
      final values = (await _result(valuesRequest) as JSArray<JSAny?>).toDart;
      final images = <String, Uint8List>{};
      for (var i = 0; i < keys.length && i < values.length; i++) {
        final key = keys[i];
        final value = values[i];
        if (key.isA<JSString>() && value.isA<JSUint8Array>()) {
          images[(key as JSString).toDart] = (value as JSUint8Array).toDart;
        }
      }
      return images;
    } catch (e) {
      debugPrint('겉모습 사진을 읽지 못했어요: $e');
      _db = null; // 닫힌 연결일 수 있으니 다음에 다시 연다.
      return {};
    }
  }

  /// 다른 탭 때문에 연결이 닫혔으면 한 번 더 열어 저장한다.
  @override
  Future<bool> write(String key, Uint8List? bytes) async =>
      await _writeOnce(key, bytes) || await _writeOnce(key, bytes);

  Future<bool> _writeOnce(String key, Uint8List? bytes) async {
    try {
      final db = await _open();
      final tx = db.callMethod<JSObject>(
        'transaction'.toJS,
        _storeName.toJS,
        'readwrite'.toJS,
      );
      final store = tx.callMethod<JSObject>(
        'objectStore'.toJS,
        _storeName.toJS,
      );
      final done = Completer<bool>();
      tx['oncomplete'] = ((JSAny? _) => done.complete(true)).toJS;
      tx['onerror'] = ((JSAny? _) {
        if (!done.isCompleted) done.complete(false);
      }).toJS;
      tx['onabort'] = ((JSAny? _) {
        if (!done.isCompleted) done.complete(false);
      }).toJS;
      if (bytes == null) {
        store.callMethod<JSAny?>('delete'.toJS, key.toJS);
      } else {
        store.callMethod<JSAny?>('put'.toJS, bytes.toJS, key.toJS);
      }
      return await done.future;
    } catch (e) {
      debugPrint('겉모습 사진을 저장하지 못했어요: $e');
      _db = null; // 닫힌 연결일 수 있으니 다음에 다시 연다.
      return false;
    }
  }
}
