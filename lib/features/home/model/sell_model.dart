class SellItem {
  final String crop;
  final String state;
  final String pincode;
  final double price;

  SellItem({
    required this.crop,
    required this.state,
    required this.pincode,
    required this.price,
  });

  factory SellItem.fromJson(Map<String, dynamic> json) {
    return SellItem(
      crop: json['crop'],
      state: json['state'],
      pincode: json['pincode'],
      price: (json['price'] as num).toDouble(),
    );
  }
}
