import 'appliance_model.dart';
import 'client_model.dart';
import 'service_order_model.dart';

/// Joined read model representing a complete Service Order with its Appliance
/// and Client data for UI rendering and WhatsApp receipt generation.
class ServiceOrderView {
  const ServiceOrderView({
    required this.order,
    required this.appliance,
    required this.client,
  });

  final ServiceOrderModel order;
  final ApplianceModel appliance;
  final ClientModel client;

  int get orderId => order.id!;
  int get clientId => client.id!;
  int get applianceId => appliance.id!;

  factory ServiceOrderView.fromJoinedMap(Map<String, Object?> row) {
    final client = ClientModel(
      id: (row['client_id'] as num).toInt(),
      name: (row['client_name'] as String?) ?? '',
      phone: row['client_phone'] as String?,
      address: row['client_address'] as String?,
      createdAt: (row['client_created_at'] as String?) ?? '',
    );

    final appliance = ApplianceModel(
      id: (row['appliance_id'] as num).toInt(),
      clientId: client.id!,
      type: (row['appliance_type'] as String?) ?? '',
      brandModel: row['appliance_brand_model'] as String?,
      notes: row['appliance_notes'] as String?,
    );

    final order = ServiceOrderModel.fromMap(<String, Object?>{
      'id': row['order_id'],
      'appliance_id': row['appliance_id'],
      'service_date': row['service_date'],
      'defect_description': row['defect_description'],
      'parts_replaced': row['parts_replaced'],
      'amount_cents': row['amount_cents'],
      'no_warranty': row['no_warranty'],
      'warranty_months': row['warranty_months'],
      'warranty_end_date': row['warranty_end_date'],
      'created_at': row['order_created_at'],
    });

    return ServiceOrderView(
      order: order,
      appliance: appliance,
      client: client,
    );
  }
}
