class CarTemplate {
  final String brand;
  final String model;
  final int year;
  final int basePrice;
  final String category;
  final String rarity;

  CarTemplate(
    this.brand,
    this.model,
    this.year,
    this.basePrice,
    this.category,
    this.rarity,
  );
}

class PartItem {
  final String name;
  final String carModel;
  final String quality;
  final int price;

  PartItem({
    required this.name,
    required this.carModel,
    required this.quality,
    required this.price,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'carModel': carModel,
      'quality': quality,
      'price': price,
    };
  }

  factory PartItem.fromJson(Map<String, dynamic> json) {
    return PartItem(
      name: json['name'],
      carModel: json['carModel'],
      quality: json['quality'],
      price: json['price'],
    );
  }
}

class GameCar {
  final CarTemplate template;
  int buyPrice;
  int value;
  int km;
  int fakeRisk;
  int motor;
  int gearbox;
  int body;
  int interior;
  int paint;
  bool listed;
  bool isScrapProject;
  bool abandoned;
  Map<String, String> parts;

  GameCar({
    required this.template,
    required this.buyPrice,
    required this.value,
    required this.km,
    this.fakeRisk = 0,
    this.motor = 50,
    this.gearbox = 50,
    this.body = 50,
    this.interior = 50,
    this.paint = 50,
    this.listed = false,
    this.isScrapProject = false,
    this.abandoned = false,
    Map<String, String>? parts,
  }) : parts = parts ?? {};

  int get score {
    return ((motor + gearbox + body + interior + paint) / 5).round();
  }

  int get profit {
    return value - buyPrice;
  }

  Map<String, dynamic> toJson() {
    return {
      'brand': template.brand,
      'model': template.model,
      'buyPrice': buyPrice,
      'value': value,
      'km': km,
      'fakeRisk': fakeRisk,
      'motor': motor,
      'gearbox': gearbox,
      'body': body,
      'interior': interior,
      'paint': paint,
      'listed': listed,
      'isScrapProject': isScrapProject,
      'abandoned': abandoned,
      'parts': parts,
    };
  }

  factory GameCar.fromJson(
    Map<String, dynamic> json,
    CarTemplate Function(String brand, String model) findTemplate,
  ) {
    final template = findTemplate(json['brand'], json['model']);
    return GameCar(
      template: template,
      buyPrice: json['buyPrice'] ?? template.basePrice,
      value: json['value'] ?? template.basePrice,
      km: json['km'] ?? 150000,
      fakeRisk: json['fakeRisk'] ?? 0,
      motor: json['motor'] ?? 50,
      gearbox: json['gearbox'] ?? 50,
      body: json['body'] ?? 50,
      interior: json['interior'] ?? 50,
      paint: json['paint'] ?? 50,
      listed: json['listed'] ?? false,
      isScrapProject: json['isScrapProject'] ?? false,
      abandoned: json['abandoned'] ?? false,
      parts: Map<String, String>.from(json['parts'] ?? {}),
    );
  }
}

class CustomerOffer {
  final String name;
  final String type;
  final int amount;

  CustomerOffer({required this.name, required this.type, required this.amount});
}

class MarketListing {
  final CarTemplate car;
  final int askingPrice;
  final String sellerType;
  final int acceptDifficulty;

  MarketListing({
    required this.car,
    required this.askingPrice,
    required this.sellerType,
    required this.acceptDifficulty,
  });
}
