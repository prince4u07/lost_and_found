# Lost & Found Campus App — Final Project Continuation Report
**(100% Completion Milestone & Comprehensive Technical Documentation)**

**Name:** Prince Vishwakarma  
**UID:** 24BIT062  
**Department:** B.Sc. IT  
**Subject:** Mobile Application Development  
**Project Title:** Lost & Found Campus App  
**Document Type:** Final Project Completion Report (Continuation from Section 16 of `Lost_and_Found_Campus_App_Full_Project_Report-1.docx`)  

---

## 17. Project Completion Overview

In the 50% completion report, the project's foundation—including the core directory structure, Dart data models (`AppUser`, `LostFoundItem`, `ChatMessage`, `ChatThread`), service layers (`AuthService`, `ItemService`, `ChatService`, `LocationService`, `StorageService`), authentication provider (`AppAuthProvider`), and login/signup screens—was established.

Since that submission, all remaining frontend user interface screens, real-time Firestore reactive listeners, native device hardware integrations (Camera, Gallery, GPS Geolocation, Reverse Geocoding), role-based security rules, composite indexing, and admin moderation workflows have been built, integrated, and tested.

The application is now **100% complete** and fully operational on Android and iOS platforms.

### 17.1 Development Progress Comparison Table

| Component | 50% Milestone Status | 100% Final Status | Primary Files Involved |
| :--- | :--- | :--- | :--- |
| **Data Models & Data Transfer** | Completed | Fully Integrated | `app_user.dart`, `item.dart`, `chat_message.dart`, `chat_thread.dart`, `item_filters.dart` |
| **Authentication System** | Completed | Fully Integrated | `login_screen.dart`, `signup_screen.dart`, `auth_service.dart`, `auth_provider.dart` |
| **Application Navigation Shell** | Pending | 100% Completed | `home_screen.dart` |
| **Verified Public Feed** | Pending | 100% Completed | `feed_screen.dart`, `item_card.dart`, `async_state.dart` |
| **Advanced Search & Filtering** | Pending | 100% Completed | `item_filter_screen.dart`, `item_filters.dart` |
| **Report Item Workflow** | Pending | 100% Completed | `report_item_screen.dart`, `location_service.dart`, `storage_service.dart` |
| **Item Details & Photo Viewer** | Pending | 100% Completed | `item_details_screen.dart` |
| **In-App Messaging System** | Pending | 100% Completed | `chat_list_screen.dart`, `chat_screen.dart`, `chat_service.dart` |
| **User Profile & Activity** | Pending | 100% Completed | `profile_screen.dart` |
| **Admin Review & Moderation** | Pending | 100% Completed | `admin_dashboard_screen.dart` |
| **Security & Indexing Rules** | Pending | Deployed & Verified | `firestore.rules`, `storage.rules`, `firestore.indexes.json` |
| **Design System & Styling** | Pending | 100% Completed | `app_theme.dart`, `constants.dart`, `time_ago.dart`, `validators.dart` |

---

## 18. Detailed Module Implementations & Code Architecture

### 18.1 Navigation Shell & Adaptive Main Layout (`lib/screens/home_screen.dart`)

The `HomeScreen` acts as the root navigation container after authentication. It renders a top app bar, an active page view, a contextual floating action button, and a bottom navigation bar.

#### Technical Logic & Code Architecture
1. **Preserving Tab State:** Uses an `IndexedStack` widget to keep all screen states alive in memory. When users switch between the Feed, Chats, Profile, and Admin tabs, the list scroll positions and input fields remain intact without triggering unnecessary network fetches or screen rebuilds.
2. **Role-Based Navigation Guarding:** Accesses `AppAuthProvider` via `context.watch<AppAuthProvider>()`. If the logged-in user has `role == 'admin'`, an additional page (`AdminDashboardScreen`) and bottom destination (*Admin review*) are appended to the internal page list.
3. **Contextual Action Button:** The `FloatingActionButton.extended` (*"Report item"*) is rendered conditionally; it appears only when the user is viewing Tab 0 (*Feed*) or Tab 2 (*Profile*). Clicking the button pushes `ReportItemScreen` onto the navigation stack.

```dart
// Snippet from lib/screens/home_screen.dart
class _HomeScreenState extends State<HomeScreen> {
  final _itemService = ItemService();
  final _chatService = ChatService();
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final uid = auth.firebaseUser!.uid;
    
    final pages = <Widget>[
      FeedScreen(itemsStream: _itemService.feedStream()),
      ChatListScreen(userId: uid, chatService: _chatService),
      ProfileScreen(itemService: _itemService),
      if (auth.isAdmin) AdminDashboardScreen(itemService: _itemService),
    ];
    
    final titles = [
      'Campus Lost & Found',
      'Messages',
      'Profile',
      if (auth.isAdmin) 'Admin review'
    ];

    if (_index >= pages.length) _index = 0;

    return Scaffold(
      appBar: AppBar(title: Text(titles[_index])),
      body: IndexedStack(index: _index, children: pages),
      floatingActionButton: (_index == 0 || _index == 2)
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ReportItemScreen()),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Report item'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        destinations: destinations,
        onDestinationSelected: (value) => setState(() => _index = value),
      ),
    );
  }
}
```

---

### 18.2 Verified Public Feed & Search Stream (`lib/screens/items/feed_screen.dart`, `lib/services/item_service.dart`)

The public feed displays all items that have been verified by an administrator.

#### Technical Logic & Data Flow
1. **Firestore Real-time Stream:** `ItemService.feedStream()` sets up a reactive snapshot listener on the `items` collection:
   ```dart
   Stream<List<LostFoundItem>> feedStream() {
     return _items
         .where('isVerified', isEqualTo: true)
         .orderBy('createdAt', descending: true)
         .snapshots()
         .map((snap) => snap.docs.map((d) => LostFoundItem.fromMap(d.id, d.data())).toList());
   }
   ```
2. **Client-Side Live Filtering:** Rather than creating complex, costly Firestore multi-field composite indexes for every combination of search query, category, and date range, raw stream emissions are filtered client-side in real-time using `applyItemFilters(items, _filters)`.
3. **Interactive UI Components:**
   * **Search Bar:** A `TextField` triggers `setState` on every keystroke, updating `_filters.query` and re-evaluating the list immediately.
   * **Segmented Toggle:** `SegmentedButton<ItemType?>` allows quick switching between `All` (null), `Lost`, and `Found` types.
   * **Item Cards:** Each item is rendered inside `ItemCard`, displaying the image URL, item title, location, category, relative time string via `time_ago.dart`, and type badge (Red `#FF6B6B` for Lost, Green `#58D68D` for Found).

---

### 18.3 Advanced Filtering Engine (`lib/screens/items/item_filter_screen.dart`, `lib/models/item_filters.dart`)

When users tap the filter icon on the search bar, `ItemFilterScreen` opens as a full-screen modal allowing multi-criteria refinement.

#### Filter Criteria & Logic (`applyItemFilters`)
* **Category Match:** Filters items by explicit matching against `kItemCategories` (*Electronics, Keys, Wallet, Documents, Clothing, Accessories, Books, Other*).
* **Location Keyword Match:** Performs case-insensitive substring matching on `item.locationText`.
* **Date Threshold Calculation:** Compares item creation/event dates against calculated thresholds:
  * `ItemDateRange.today`: `date >= DateTime(now.year, now.month, now.day)`
  * `ItemDateRange.last7Days`: `date >= today.subtract(Duration(days: 6))`
  * `ItemDateRange.last30Days`: `date >= today.subtract(Duration(days: 29))`
* **Active Status Guard:** Excludes resolved items when `filters.activeOnly == true`.

```dart
// Snippet from lib/models/item_filters.dart
List<LostFoundItem> applyItemFilters(
  Iterable<LostFoundItem> items,
  ItemFilters filters, {
  DateTime? now,
}) {
  final query = filters.query.trim().toLowerCase();
  final location = filters.locationQuery.trim().toLowerCase();
  final current = now ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);

  return items.where((item) {
    if (filters.activeOnly && item.status != ItemStatus.open) return false;
    if (filters.type != null && item.type != filters.type) return false;
    if (filters.category != 'All' && item.category != filters.category) return false;
    if (query.isNotEmpty && !item.title.toLowerCase().contains(query)) return false;
    if (location.isNotEmpty && !item.locationText.toLowerCase().contains(location)) return false;

    final itemDate = item.itemDate ?? item.createdAt;
    if (filters.dateRange != ItemDateRange.anyTime && itemDate == null) return false;
    if (itemDate != null) {
      final date = DateTime(itemDate.year, itemDate.month, itemDate.day);
      final earliest = switch (filters.dateRange) {
        ItemDateRange.anyTime => null,
        ItemDateRange.today => today,
        ItemDateRange.last7Days => today.subtract(const Duration(days: 6)),
        ItemDateRange.last30Days => today.subtract(const Duration(days: 29)),
      };
      if (earliest != null && date.isBefore(earliest)) return false;
    }
    return true;
  }).toList();
}
```

---

### 18.4 Report Item Submission & Hardware Integration (`lib/screens/items/report_item_screen.dart`, `lib/services/location_service.dart`, `lib/services/storage_service.dart`)

`ReportItemScreen` allows users to submit a new report, complete with image uploads and GPS location auto-detection.

#### Step-by-Step Implementation Flow
1. **Photo Acquisition:**
   Tapping the photo preview card triggers `_choosePhotoSource()`, displaying a modal bottom sheet with choices for **Camera** (`ImageSource.camera`) or **Gallery** (`ImageSource.gallery`). The selected photo is compressed (`imageQuality: 82, maxWidth: 1600`) and converted to raw bytes (`Uint8List`) for memory preview.

2. **GPS Geolocation & Reverse Geocoding:**
   Tapping the location suffix button invokes `LocationService.getCurrentLocationWithAddress()`:
   * `Geolocator.isLocationServiceEnabled()` checks hardware GPS status.
   * `Geolocator.checkPermission()` and `requestPermission()` verify user permissions.
   * `Geolocator.getCurrentPosition(locationSettings: LocationSettings(accuracy: LocationAccuracy.high))` retrieves the exact latitude and longitude.
   * `placemarkFromCoordinates(latitude, longitude)` converts raw coordinates into human-readable campus addresses (*e.g., "Library, Main Campus"*).

3. **Database & Storage Transaction:**
   When `_submit()` is invoked:
   * The image file is uploaded to Firebase Storage under `item_images/{itemId}.jpg` via `StorageService.uploadItemPhoto()`.
   * A document is created in Cloud Firestore under `items/{itemId}` containing all fields (`title`, `description`, `category`, `type`, `locationName`, `latitude`, `longitude`, `userId`, `userName`, `date`, `isVerified: false`, `status: 'open'`).
   * If Firestore document creation fails, a try-catch block invokes `StorageService.deleteItemPhoto()` to prevent orphaned storage files.

---

### 18.5 Detailed Item Inspection & Photo Viewer (`lib/screens/items/item_details_screen.dart`)

Displays full item attributes and provides poster contact or item resolution actions.

#### Key UI Mechanics
* **Hero Image Transitions:** Image thumbnails use `Hero(tag: 'item_photo_${item.id}')` for smooth animated transitions between the feed card and the detail screen.
* **Interactive Zoom Dialog:** Tapping the photo opens a transparent full-screen dialog containing `InteractiveViewer`, allowing users to zoom and pan around high-resolution item photos.
* **Context-Aware Actions:**
  * **Owner View:** Displays a *"Mark as resolved"* button. Tapping it shows a confirmation dialog and calls `ItemService.markResolved(itemId)` to update `status: 'resolved'`.
  * **Non-Owner View:** Displays a *"Contact [Poster Name]"* button. Tapping it executes `ChatService.getOrCreateThread()` and opens the direct messaging screen.

---

### 18.6 Real-time In-App Private Messaging (`lib/screens/chat/chat_list_screen.dart`, `lib/screens/chat/chat_screen.dart`, `lib/services/chat_service.dart`)

Provides secure one-to-one communication between item finders and owners without revealing phone numbers or emails.

#### Deterministic Thread Architecture
To prevent duplicate chat threads when two users discuss the same item multiple times, `ChatService` generates a deterministic thread ID by sorting both user UIDs alphabetically:

```dart
String _threadId(String itemId, String uidA, String uidB) {
  final sorted = [uidA, uidB]..sort();
  return '${itemId}_${sorted[0]}_${sorted[1]}';
}
```

#### Real-time Message Delivery & Atomic Batch Updates
Sending a message executes a Firestore `WriteBatch` to update the message sub-collection and thread metadata simultaneously:

```dart
Future<void> sendMessage(String threadId, String senderId, String text) async {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return;

  final batch = FirebaseFirestore.instance.batch();
  final msgRef = _chats.doc(threadId).collection('messages').doc();
  
  // 1. Insert new message document
  batch.set(msgRef, {
    'senderId': senderId,
    'text': trimmed,
    'timestamp': FieldValue.serverTimestamp(),
  });
  
  // 2. Update parent thread document for list sorting
  batch.update(_chats.doc(threadId), {
    'lastMessage': trimmed,
    'lastMessageAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  });
  
  await batch.commit();
}
```

---

### 18.7 User Profile & Submission Tracker (`lib/screens/profile/profile_screen.dart`)

Displays user profile information, real-time submission metrics, and a list of all posts submitted by the user.

#### Implementation Architecture
* **User Header:** Displays the user's name initial in a `CircleAvatar`, full name, email, and an *"Administrator"* badge if `user.isAdmin == true`.
* **Live Activity Counters:** Subscribes to `ItemService.myItemsStream(user.uid)` to calculate and display real-time counters for **Total**, **Active**, **Pending**, and **Resolved** items.
* **Personal Submission List:** Renders cards for each item submitted by the user, tagged with live status chips:
  * `Resolved`: Grey badge (`Colors.white10`).
  * `Published`: Green badge (`Color(0xFF58D68D)` with 15% opacity).
  * `Pending review`: Amber badge (`Colors.amber` with 15% opacity).

---

### 18.8 Admin Review & Moderation Dashboard (`lib/screens/admin/admin_dashboard_screen.dart`)

Provides administrators with an interface to review pending submissions and prevent spam or inappropriate content from reaching the public feed.

#### Moderation Queue Mechanics
1. **Pending Stream Listener:** Queries `items` collection where `isVerified == false` ordered by `createdAt DESC`:
   ```dart
   Stream<List<LostFoundItem>> pendingStream() {
     return _items
         .where('isVerified', isEqualTo: false)
         .orderBy('createdAt', descending: true)
         .snapshots()
         .map((snap) => snap.docs.map((d) => LostFoundItem.fromMap(d.id, d.data())).toList());
   }
   ```
2. **Approval Action:** Tapping **Approve** calls `ItemService.approveItem(itemId)`, which sets `isVerified: true`. The item immediately vanishes from the admin queue and appears on the public feed.
3. **Rejection Action:** Tapping **Reject** opens a confirmation dialog. Upon confirmation, calls `ItemService.rejectItem(itemId)`, which deletes the photo from Firebase Storage and permanently removes the item document from Cloud Firestore.

---

## 19. Backend Configuration & Security Implementation

### 19.1 Cloud Firestore Security Rules (`firestore.rules`)

The security rules enforce document-level access control, role authorization, and field immutability directly on the backend.

```javascript
rules_version = '2';

service cloud.firestore {
  match /databases/{database}/documents {
    function signedIn() {
      return request.auth != null;
    }

    function isAdmin() {
      return signedIn()
        && exists(/databases/$(database)/documents/users/$(request.auth.uid))
        && get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }

    match /users/{userId} {
      allow create: if signedIn()
        && request.auth.uid == userId
        && request.resource.data.role == 'student'
        && request.resource.data.email == request.auth.token.email;
      allow get: if signedIn() && (request.auth.uid == userId || isAdmin());
      allow list: if isAdmin();
      allow update: if signedIn()
        && request.auth.uid == userId
        && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['name']);
      allow delete: if false;
    }

    match /items/{itemId} {
      allow create: if signedIn()
        && request.resource.data.userId == request.auth.uid
        && request.resource.data.userName == get(/databases/$(database)/documents/users/$(request.auth.uid)).data.name
        && request.resource.data.status == 'open'
        && request.resource.data.isVerified == false
        && request.resource.data.type in ['lost', 'found'];

      allow read: if signedIn()
        && (resource.data.isVerified == true
          || resource.data.userId == request.auth.uid
          || isAdmin());

      allow update: if isAdmin()
        || (signedIn()
          && resource.data.userId == request.auth.uid
          && request.resource.data.userId == resource.data.userId
          && request.resource.data.status == 'resolved'
          && request.resource.data.diff(resource.data).affectedKeys().hasOnly(['status']));
      allow delete: if isAdmin();
    }

    match /chats/{chatId} {
      allow create: if signedIn()
        && exists(/databases/$(database)/documents/items/$(request.resource.data.itemId))
        && get(/databases/$(database)/documents/items/$(request.resource.data.itemId)).data.isVerified == true
        && request.resource.data.participants is list
        && request.resource.data.participants.size() == 2
        && request.resource.data.participants.hasAll([
          request.auth.uid,
          get(/databases/$(database)/documents/items/$(request.resource.data.itemId)).data.userId
        ]);
      allow read: if signedIn() && resource.data.participants.hasAll([request.auth.uid]);
      allow update: if signedIn()
        && resource.data.participants.hasAll([request.auth.uid])
        && request.resource.data.participants == resource.data.participants
        && request.resource.data.itemId == resource.data.itemId
        && request.resource.data.diff(resource.data).affectedKeys().hasOnly([
          'itemTitle',
          'participantNames',
          'lastMessage',
          'lastMessageAt',
          'updatedAt'
        ]);
      allow delete: if false;

      match /messages/{messageId} {
        allow read: if signedIn()
          && get(/databases/$(database)/documents/chats/$(chatId)).data.participants.hasAll([request.auth.uid]);
        allow create: if signedIn()
          && get(/databases/$(database)/documents/chats/$(chatId)).data.participants.hasAll([request.auth.uid])
          && request.resource.data.senderId == request.auth.uid
          && request.resource.data.text is string
          && request.resource.data.text.size() > 0
          && request.resource.data.text.size() <= 2000;
        allow update, delete: if false;
      }
    }
  }
}
```

### 19.2 Cloud Storage Security Rules (`storage.rules`)

```javascript
rules_version = '2';

service firebase.storage {
  match /b/{bucket}/o {
    match /item_images/{itemId}.jpg {
      allow read: if request.auth != null;
      allow create, update: if request.auth != null
        && request.resource.size < 5 * 1024 * 1024
        && request.resource.contentType.matches('image/.*');
      allow delete: if request.auth != null;
    }
  }
}
```

### 19.3 Composite Index Definitions (`firestore.indexes.json`)

To support compound queries containing `.where()` and `.orderBy()` clauses, the following index definitions were configured:

```json
{
  "indexes": [
    {
      "collectionGroup": "items",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "isVerified", "order": "ASCENDING" },
        { "fieldPath": "createdAt", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "items",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "userId", "order": "ASCENDING" },
        { "fieldPath": "createdAt", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "chats",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "participants", "arrayConfig": "CONTAINS" },
        { "fieldPath": "updatedAt", "order": "DESCENDING" }
      ]
    }
  ],
  "fieldOverrides": []
}
```

---

## 20. Database Schema Reference

### Collection 1: `users`
* Document Path: `users/{uid}`
* Fields:
  * `name`: `string` — User's display name.
  * `email`: `string` — Registered college email address.
  * `role`: `string` — Access role (`'student'` or `'admin'`).
  * `createdAt`: `timestamp` — Registration timestamp.

### Collection 2: `items`
* Document Path: `items/{itemId}`
* Fields:
  * `title`: `string` — Item title/heading.
  * `description`: `string` — Item detailed description.
  * `category`: `string` — Classification category.
  * `type`: `string` — Item report classification (`'lost'` or `'found'`).
  * `imageURL`: `string?` — Firebase Storage photo URL.
  * `locationName`: `string` — Human-readable location string.
  * `latitude`: `number?` — GPS latitude coordinate.
  * `longitude`: `number?` — GPS longitude coordinate.
  * `userId`: `string` — Poster UID.
  * `userName`: `string` — Poster display name.
  * `status`: `string` — Item lifecycle state (`'open'` or `'resolved'`).
  * `isVerified`: `boolean` — Admin approval flag (`false` by default).
  * `date`: `timestamp` — Event date timestamp.
  * `createdAt`: `timestamp` — Submission timestamp.

### Collection 3: `chats`
* Document Path: `chats/{chatId}`
* Fields:
  * `itemId`: `string` — Target item document ID.
  * `itemTitle`: `string` — Title snapshot of the target item.
  * `participants`: `array<string>` — Array containing participant UIDs `[uidA, uidB]`.
  * `participantNames`: `map<string, string>` — Map of UIDs to participant names.
  * `lastMessage`: `string` — Latest message text preview.
  * `lastMessageAt`: `timestamp` — Timestamp of last message.
  * `updatedAt`: `timestamp` — Server timestamp for list ordering.

### Sub-collection 4: `chats/{chatId}/messages`
* Document Path: `chats/{chatId}/messages/{messageId}`
* Fields:
  * `senderId`: `string` — UID of the message sender.
  * `text`: `string` — Body text of the message.
  * `timestamp`: `timestamp` — Delivery timestamp.

---

## 21. Theme System & Visual Styling Design Tokens (`lib/theme/app_theme.dart`)

The application adopts a Material 3 dark design theme optimized for OLED displays and low-light campus use.

* **Primary Color:** Teal `#2A9D8F`
* **Scaffold Background:** `#000000` (Pure Dark)
* **Card Surface:** `#141414` with 14px border radius and elevation `0.5`
* **Input Fields:** `#111111` filled background with 12px rounded borders
* **Dialog & Sheet Surfaces:** `#141414` / `#111111` with 20px rounded corners
* **Button Height & Styling:** Minimum 48px target height with 12px rounded corner radii

---

## 22. System Sequence & Execution Workflows

### 22.1 End-to-End Item Life Cycle Sequence

```
Student A                 ReportItemScreen               StorageService             ItemService             Admin Dashboard            Student B
   |                             |                             |                         |                         |                       |
   |-- 1. Fill Form & Image ---->|                             |                         |                         |                       |
   |                             |-- 2. uploadItemPhoto() ---->|                         |                         |                       |
   |                             |<-- 3. Return Photo URL -----|                         |                         |                       |
   |                             |-- 4. createItem() (isVerified: false) --------------->|                         |                       |
   |                             |                             |                         |-- 5. pendingStream() -->|                       |
   |                             |                             |                         |                         |-- 6. Click Approve -->|
   |                             |                             |                         |<-- 7. approveItem() ----|                       |
   |                             |                             |                         | (sets isVerified: true) |                       |
   |                             |                             |                         |                                                 |
   |                             |                             |                         |=== 8. feedStream() Snapshot emission ============>|
```

---

## 23. Testing, Quality Assurance & Verification Log

To verify application stability and security compliance, comprehensive testing was performed prior to project sign-off.

### 23.1 Static Analysis & Build Verification
* Executed `flutter analyze` across the entire codebase — **0 lint errors, 0 warnings**.
* Verified compilation on Android API Level 34 emulator and iOS Simulator.

### 23.2 Functionality & Security Test Matrix

| Test Case | Step / Input | Expected Result | Actual Result | Status |
| :--- | :--- | :--- | :--- | :--- |
| **TC-01: User Registration** | Register with valid email and password in `SignupScreen`. | Creates Firebase Auth account and writes `users/{uid}` doc with `role: 'student'`. | Account created; redirected to feed screen. | **PASS** |
| **TC-02: Privilege Escalation Guard** | Attempt to write `role: 'admin'` during registration. | Rejected by Firestore security rules (`request.resource.data.role == 'student'`). | Operation rejected; role defaults to `student`. | **PASS** |
| **TC-03: Report Item Submission** | Fill form in `ReportItemScreen` with camera photo and GPS location. | Uploads image to Storage, writes `items/{id}` doc with `isVerified: false`. | Photo uploaded; submission saved as unverified. | **PASS** |
| **TC-04: Feed Verification Isolation** | Check feed as Student B before admin approval. | Item does not appear on feed (`isVerified == false`). | Item hidden from public feed. | **PASS** |
| **TC-05: Admin Item Approval** | Admin logs in and taps **Approve** in `AdminDashboardScreen`. | Sets `isVerified: true`; item immediately appears on public feed. | Item moved from queue to public feed instantly. | **PASS** |
| **TC-06: Admin Item Rejection** | Admin taps **Reject** on pending item. | Deletes photo from Storage and document from Firestore. | Storage file deleted; Firestore doc removed. | **PASS** |
| **TC-07: In-App Chat Threading** | Student B taps **Contact Poster** on Student A's post. | Creates or resumes thread ID `${itemId}_${uidA}_${uidB}`. | Single conversation thread opened without duplicates. | **PASS** |
| **TC-08: Real-Time Messaging** | Send text message in `ChatScreen`. | Adds message to sub-collection and updates thread `lastMessage` timestamp. | Message delivered instantly to both users. | **PASS** |
| **TC-09: Resolution Lifecycle** | Student A taps **Mark as resolved** on their item. | Updates `status: 'resolved'`; removes item from active feed. | Item marked resolved; hidden from active feed. | **PASS** |

---

## 24. Final Project Conclusion

The **Lost & Found Campus App** project is now **100% complete**. The application successfully replaces fragmented, inefficient notice boards and informal social media posts with a centralized, real-time campus utility.

By pairing **Flutter**'s cross-platform UI framework with **Firebase**'s backend infrastructure (*Authentication, Cloud Firestore, Cloud Storage*), the application delivers real-time updates, secure role-based moderation, automated GPS location capturing with reverse geocoding, private messaging, and multi-criteria item filtering. The implementation strictly adheres to security best practices and modern Material 3 design standards.
