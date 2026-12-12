import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

/// A member's own profile images.
///
/// Where the bytes live: Cloud Storage for Firebase requires the Blaze
/// (pay-as-you-go) plan, and this project is on Spark, so there is no bucket.
/// The images are therefore compressed in the browser and stored as base64
/// JPEG inside one Firestore document at /profileMedia/{uid}. Firestore caps a
/// document at 1 MiB; the browser keeps the photo near 40 KB and the cover near
/// 150 KB, far below that. If Storage is ever switched on, only this file and
/// the save calls in the auth controller change; the screens stay the same.
class ProfileMedia {
  ProfileMedia({required this.uid, this.photo, this.cover});

  final String uid;
  final String? photo; // base64 JPEG, no data: prefix
  final String? cover;

  bool get hasPhoto => photo != null && photo!.isNotEmpty;
  bool get hasCover => cover != null && cover!.isNotEmpty;

  Uint8List? _photoBytes;
  bool _photoDone = false;
  Uint8List? _coverBytes;
  bool _coverDone = false;

  Uint8List? get photoBytes {
    if (!_photoDone) {
      _photoDone = true;
      _photoBytes = _decode(photo);
    }
    return _photoBytes;
  }

  Uint8List? get coverBytes {
    if (!_coverDone) {
      _coverDone = true;
      _coverBytes = _decode(cover);
    }
    return _coverBytes;
  }

  static Uint8List? _decode(String? s) {
    if (s == null || s.isEmpty) return null;
    try {
      return base64Decode(s);
    } catch (_) {
      return null; // a damaged value must never crash a screen
    }
  }

  static ProfileMedia? fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    if (m == null) return null;
    final p = m['photo'];
    final c = m['cover'];
    return ProfileMedia(
      uid: d.id,
      photo: p is String ? p : null,
      cover: c is String ? c : null,
    );
  }
}

/// Reads another member's images. Rules only allow this for signed-in members,
/// and only while that member has a published public profile. Returns null on
/// any failure so a directory card still renders without its picture.
Future<ProfileMedia?> fetchProfileMedia(String uid) async {
  try {
    final d = await FirebaseFirestore.instance.collection('profileMedia').doc(uid).get();
    return ProfileMedia.fromDoc(d);
  } catch (_) {
    return null;
  }
}
