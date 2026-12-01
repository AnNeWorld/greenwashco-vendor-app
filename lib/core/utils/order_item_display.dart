/// Order.items is a discriminated union (itemType: "service" | "product" | "charge"),
/// so only one of these fields is ever populated per item — check all of them rather
/// than assuming a "product" ref exists (that's only true for itemType "product").
String getItemDisplayName(dynamic item) {
  if (item is! Map) return 'Item';

  final garmentType = item['garmentType']?.toString();
  final serviceName = item['serviceName']?.toString();
  final hasGarment = garmentType != null && garmentType.isNotEmpty;
  final hasService = serviceName != null && serviceName.isNotEmpty;

  // Garment-priced service lines carry both fields — show garment + service
  // (e.g. "T-Shirt · Wash & Fold") instead of picking just one.
  if (hasGarment && hasService) return '$garmentType · $serviceName';
  if (hasService) return serviceName;
  if (item['chargeLabel'] != null && item['chargeLabel'].toString().isNotEmpty) {
    return item['chargeLabel'].toString();
  }
  if (item['productName'] != null && item['productName'].toString().isNotEmpty) {
    return item['productName'].toString();
  }
  if (hasGarment) return garmentType;
  if (item['name'] != null && item['name'].toString().isNotEmpty) {
    return item['name'].toString();
  }

  final service = item['serviceId'];
  if (service is Map) {
    return (service['name'] ?? service['serviceName'] ?? 'Item').toString();
  }
  if (service is String && service.isNotEmpty) return service;

  final product = item['product'];
  if (product is Map && product['name'] != null) return product['name'].toString();
  if (product is String && product.isNotEmpty) return product;

  return 'Item';
}
