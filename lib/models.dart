class Gift {
  String id;
  String title;
  String desc;
  String price;
  String oldPrice;
  String badge;
  String category;
  bool featured;
  String image;

  Gift({
    required this.id,
    required this.title,
    this.desc = '',
    this.price = '',
    this.oldPrice = '',
    this.badge = '',
    this.category = '',
    this.featured = false,
    required this.image,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'desc': desc,
        'price': price,
        'oldPrice': oldPrice,
        'badge': badge,
        'category': category,
        'featured': featured,
        'image': image,
      };

  factory Gift.fromJson(Map<String, dynamic> j) => Gift(
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? '').toString(),
        desc: (j['desc'] ?? '').toString(),
        price: (j['price'] ?? '').toString(),
        oldPrice: (j['oldPrice'] ?? '').toString(),
        badge: (j['badge'] ?? '').toString(),
        category: (j['category'] ?? '').toString(),
        featured: j['featured'] == true,
        image: (j['image'] ?? '').toString(),
      );
}

class OrderRecord {
  String id;
  String kind; // 'gift' | 'custom'
  String title;
  String message;
  String image;
  int createdAt;

  OrderRecord({
    required this.id,
    required this.kind,
    required this.title,
    required this.message,
    this.image = '',
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind,
        'title': title,
        'message': message,
        'image': image,
        'createdAt': createdAt,
      };

  factory OrderRecord.fromJson(Map<String, dynamic> j) => OrderRecord(
        id: (j['id'] ?? '').toString(),
        kind: (j['kind'] ?? 'gift').toString(),
        title: (j['title'] ?? '').toString(),
        message: (j['message'] ?? '').toString(),
        image: (j['image'] ?? '').toString(),
        createdAt: int.tryParse('${j['createdAt'] ?? ''}') ?? 0,
      );
}
