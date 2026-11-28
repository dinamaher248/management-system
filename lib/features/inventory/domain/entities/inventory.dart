class Inventory {
  final int id;
  final int totalCratesOwned;
  final int warehouseCrates;
  final int customerCrates;
  final int damagedCrates;
  final int lostCrates;
  final String updatedAt;

  Inventory({
    required this.id,
    required this.totalCratesOwned,
    required this.warehouseCrates,
    required this.customerCrates,
    required this.damagedCrates,
    required this.lostCrates,
    required this.updatedAt,
  });
}
