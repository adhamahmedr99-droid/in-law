import 'package:cloud_firestore/cloud_firestore.dart';
import 'models.dart';

/// Reads and writes the signed-in lawyer's own clients. Path: /users/{uid}/clients/{id}.
/// Nothing from here is ever written outside /users/{uid}.
class WorkspaceRepo {
  WorkspaceRepo(this.uid);
  final String uid;

  CollectionReference<Map<String, dynamic>> get _col =>
      FirebaseFirestore.instance.collection('users').doc(uid).collection('clients');

  Stream<List<Client>> watch() => _col.snapshots().map((s) => [for (final d in s.docs) Client.fromMap({...d.data(), 'id': d.id})]);

  Future<void> save(Client c) => _col.doc(c.id).set(c.toMap());
  Future<void> delete(String id) => _col.doc(id).delete();

  /// Writes imported clients in batches of 400. Returns how many were written.
  Future<int> importAll(List<Client> list) async {
    var n = 0;
    for (var i = 0; i < list.length; i += 400) {
      final b = FirebaseFirestore.instance.batch();
      for (final c in list.skip(i).take(400)) {
        b.set(_col.doc(c.id), c.toMap());
        n++;
      }
      await b.commit();
    }
    return n;
  }
}
