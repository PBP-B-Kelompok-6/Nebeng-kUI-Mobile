import 'package:flutter_test/flutter_test.dart';
import 'package:nebengkui_mobile/forum/models/ride_post.dart';

void main() {
  group('RidePost', () {
    test('fromJson memetakan balasan API forum', () {
      final post = RidePost.fromJson({
        'id': 7,
        'author': 'vincent',
        'pickup_point': 'Gerbang Kutek',
        'destination': 'Fakultas Teknik',
        'departure_time': '2026-12-20T07:30:00Z',
        'max_quota': 3,
        'filled_quota': 3,
        'seats_left': 0,
        'status': 'penuh',
        'notes': 'Motor',
        'created_at': '2026-12-10T01:00:00Z',
        'is_mine': true,
        'my_reservation_status': null,
        'pending_count': 2,
      });

      expect(post.id, 7);
      expect(post.pickupPoint, 'Gerbang Kutek');
      expect(post.isFull, isTrue);
      expect(post.statusLabel, 'Penuh');
      expect(post.isMine, isTrue);
      expect(post.myReservationStatus, isNull);
      expect(post.pendingCount, 2);
    });

    test('fromJson memakai nilai default untuk field opsional', () {
      final post = RidePost.fromJson({
        'id': 1,
        'pickup_point': 'A',
        'destination': 'B',
        'departure_time': '2026-12-20T07:30:00Z',
      });

      expect(post.notes, '');
      expect(post.isFull, isFalse);
      expect(post.isMine, isFalse);
      expect(post.pendingCount, 0);
    });

    test('RidePostInput.toJson mengirim waktu dalam UTC dan tanpa id', () {
      final json = RidePostInput(
        kendaraanId: 1,
        pickupNodeId: 10,
        destinationNodeId: 20,
        departureTime: DateTime.utc(2026, 12, 20, 7, 30),
      ).toJson();

      expect(json['kendaraan'], 1);
      expect(json['pickup_node'], 10);
      expect(json['destination_node'], 20);
      expect(json['departure_time'], '2026-12-20T07:30:00.000Z');
      expect(json['notes'], '');
      expect(json.containsKey('id'), isFalse);
    });
  });
}
