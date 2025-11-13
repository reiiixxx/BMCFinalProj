import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // For formatting the date

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final User? _user = FirebaseAuth.instance.currentUser;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    if (_user == null) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      final querySnapshot = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: _user!.uid)
          .orderBy('createdAt', descending: true)
          .get();

      // Convert to list
      _notifications = querySnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'title': data['title'] ?? 'No Title',
          'body': data['body'] ?? '',
          'createdAt': data['createdAt'],
          'isRead': data['isRead'] ?? false,
        };
      }).toList();

      // Mark as read
      await _markNotificationsAsRead();

    } catch (e) {
      // Handle error
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // 1. This function will mark all unread notifications as "read"
  Future<void> _markNotificationsAsRead() async {
    // 2. Use a "WriteBatch" to update multiple documents at once
    final batch = _firestore.batch();

    for (var notification in _notifications) {
      if (notification['isRead'] == false) {
        // 3. If it's unread, add an "update" operation to the batch
        batch.update(
            _firestore.collection('notifications').doc(notification['id']),
            {'isRead': true}
        );
      }
    }

    // 4. "Commit" the batch, sending all updates to Firestore
    await batch.commit();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
      ),
      body: _user == null
          ? const Center(child: Text('Please log in.'))
          : _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
          ? const Center(child: Text('You have no notifications.'))
          : ListView.builder(
        itemCount: _notifications.length,
        itemBuilder: (context, index) {
          final data = _notifications[index];
          final timestamp = (data['createdAt'] as Timestamp?);
          final formattedDate = timestamp != null
              ? DateFormat('MM/dd/yy hh:mm a').format(timestamp.toDate())
              : '';

          // 7. Check if this notification was *just* read
          final bool wasUnread = data['isRead'] == false;

          return ListTile(
            // 8. Show a "new" icon if it was unread
            leading: wasUnread
                ? const Icon(Icons.circle, color: Colors.deepPurple, size: 12)
                : const Icon(Icons.circle_outlined, color: Colors.grey, size: 12),
            title: Text(
              data['title'] ?? 'No Title',
              style: TextStyle(
                fontWeight: wasUnread ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            subtitle: Text(
              '${data['body'] ?? ''}\n$formattedDate',
            ),
            isThreeLine: true,
          );
        },
      ),
    );
  }
}