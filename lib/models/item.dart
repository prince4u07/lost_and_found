import 'package:cloud_firestore/cloud_firestore.dart';

enum ItemType { lost, found }

enum ItemStatus { open, resolved }

class LostFoundItem {
  final String id;
  final String title;
  final String description;
  final String category;
  final ItemType type;
  final String? photoUrl;
  final String locationText;
  final double? latitude;
  final double? longitude;
  final String postedBy;
  final String postedByName;
  final ItemStatus status;
  final bool isVerified;
  final DateTime? itemDate;
  final DateTime? createdAt;

  LostFoundItem({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.type,
    this.photoUrl,
    required this.locationText,
    this.latitude,
    this.longitude,
    required this.postedBy,
    required this.postedByName,
    this.status = ItemStatus.open,
    this.isVerified = false,
    this.itemDate,
    this.createdAt,
  });

  factory LostFoundItem.fromMap(String id, Map<String, dynamic> map) {
    return LostFoundItem(
      id: id,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      category: map['category'] ?? 'Other',
      type: (map['type'] == 'found') ? ItemType.found : ItemType.lost,
      photoUrl: map['imageURL'] ?? map['photoUrl'],
      locationText: map['locationName'] ?? map['locationText'] ?? '',
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      postedBy: map['userId'] ?? map['postedBy'] ?? '',
      postedByName: map['userName'] ?? map['postedByName'] ?? '',
      status:
          (map['status'] == 'resolved') ? ItemStatus.resolved : ItemStatus.open,
      isVerified: map['isVerified'] ?? false,
      itemDate: (map['date'] as Timestamp?)?.toDate(),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'category': category,
      'type': type == ItemType.found ? 'found' : 'lost',
      'imageURL': photoUrl,
      'locationName': locationText,
      'latitude': latitude,
      'longitude': longitude,
      'userId': postedBy,
      'userName': postedByName,
      'status': status == ItemStatus.resolved ? 'resolved' : 'open',
      'isVerified': isVerified,
      'date': Timestamp.fromDate(itemDate ?? DateTime.now()),
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
