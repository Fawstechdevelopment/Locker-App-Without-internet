import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreLockerService {
  FirestoreLockerService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  CollectionReference<Map<String, dynamic>> get _lockersCol =>
      _db.collection('Lockers');

  /// Seed lockers as a rows x cols grid only if the collection is empty.
  /// Each locker doc fields:
  /// - number: 1..(rows*cols)
  /// - row, col: 0-based indexes
  /// - occupied: false by default
  /// - itemName: '' by default
  /// - lastUpdated: server timestamp
  Future<void> seedLockersIfEmpty({int rows = 5, int cols = 5}) async {
    final exists = await _lockersCol.limit(1).get();
    if (exists.docs.isNotEmpty) return;

    final batch = _db.batch();
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final int number = c * rows + r + 1; // column-wise numbering
        final docId = 'L$number';
        final docRef = _lockersCol.doc(docId);
        batch.set(docRef, {
          'number': number,
          'row': r,
          'col': c,
          'occupied': false,
          'itemName': '',
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      }
    }
    await batch.commit();
  }

  /// Add a single locker. Useful if adding lockers incrementally.
  Future<void> addLocker({
    required int number,
    required int row,
    required int col,
    bool occupied = false,
    String itemName = '',
  }) async {
    final docRef = _lockersCol.doc('L$number');
    await docRef.set({
      'number': number,
      'row': row,
      'col': col,
      'occupied': occupied,
      'itemName': itemName,
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Update locker occupied status and optional item name.
  Future<void> updateLockerStatus({
    required int number,
    required bool occupied,
    String? itemName,
  }) async {
    final docRef = _lockersCol.doc('L$number');
    await docRef.update({
      'occupied': occupied,
      if (itemName != null) 'itemName': itemName,
      'lastUpdated': FieldValue.serverTimestamp(),
    });
  }

  /// Stream of all lockers ordered by number.
  Stream<QuerySnapshot<Map<String, dynamic>>> lockersStream() {
    return _lockersCol.orderBy('number').snapshots();
  }

  /// Get all lockers once.
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getAllLockers() async {
    final snap = await _lockersCol.orderBy('number').get();
    return snap.docs;
  }
}