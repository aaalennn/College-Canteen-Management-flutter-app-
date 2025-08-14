import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<bool> checkUserExists(String mobile) async {
    var user = await _db.collection("users").doc(mobile).get();
    return user.exists;
  }

  Future<void> addUser(String mobile, String name) async {
    await _db.collection("users").doc(mobile).set({
      "name": name,
      "mobile": mobile,
      "created_at": FieldValue.serverTimestamp(),
    });
  }
}
