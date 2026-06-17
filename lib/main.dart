import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const CarTradeGame());
}

class CarTradeGame extends StatefulWidget {
  const CarTradeGame({super.key});

  @override
  State<CarTradeGame> createState() => _CarTradeGameState();
}

class _CarTradeGameState extends State<CarTradeGame> {
  int balance = 500000;
  int xp = 0;
  int day = 1;
  int tab = 0;

  final random = Random();
  final List<GameCar> garage = [];
  GameCar? projectCar;
  final Map<String, String> cart = {};

  final List<CarTemplate> cars = [
    CarTemplate('BMW', 'E36 320i', 1996, 420000),
    CarTemplate('BMW', 'E46 320i', 2001, 620000),
    CarTemplate('Mercedes', 'C200', 2000, 780000),
    CarTemplate('Audi', 'A4', 2004, 690000),
    CarTemplate('Volkswagen', 'Golf 4', 2002, 430000),
    CarTemplate('Honda', 'Civic', 2008, 520000),
    CarTemplate('Toyota', 'Corolla', 2012, 600000),
    CarTemplate('Renault', 'Clio', 2015, 410000),
    CarTemplate('Fiat', 'Egea', 2018, 560000),
    CarTemplate('Tofaş', 'Şahin', 1994, 180000),
  ];

  final List<String> requiredParts = [
    'Şasi',
    'Motor',
    'Şanzıman',
    'Kaput',
    'Kapılar',
    'Farlar',
    'Tampon',
    'Jant',
    'İç Döşeme',
    'Boya',
  ];

  @override
  void initState() {
    super.initState();
    loadGame();
  }

  String money(int v) {
    return '${v.toString().replaceAllMapped(RegExp(r"(\d)(?=(\d{3})+(?!\d))"), (m) => "${m[1]}.")} TL';
  }

  CarTemplate findTemplate(String brand, String model) {
    return cars.firstWhere(
      (c) => c.brand == brand && c.model == model,
      orElse: () => cars.first,
    );
  }

  Future<void> saveGame() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setInt('balance', balance);
    prefs.setInt('xp', xp);
    prefs.setInt('day', day);
    prefs.setString(
      'garage',
      jsonEncode(garage.map((e) => e.toJson()).toList()),
    );
    if (projectCar == null) {
      prefs.remove('projectCar');
    } else {
      prefs.setString('projectCar', jsonEncode(projectCar!.toJson()));
    }
  }

  Future<void> loadGame() async {
    final prefs = await SharedPreferences.getInstance();
    balance = prefs.getInt('balance') ?? 500000;
    xp = prefs.getInt('xp') ?? 0;
    day = prefs.getInt('day') ?? 1;

    garage.clear();
    final garageText = prefs.getString('garage');
    if (garageText != null) {
      final list = jsonDecode(garageText) as List;
      for (final item in list) {
        garage.add(GameCar.fromJson(item, findTemplate));
      }
    }

    final projectText = prefs.getString('projectCar');
    if (projectText != null) {
      projectCar = GameCar.fromJson(jsonDecode(projectText), findTemplate);
    }

    setState(() {});
  }

  void msg(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> buyMarketCar(CarTemplate c) async {
    final price = (c.basePrice * (0.85 + random.nextDouble() * 0.3)).toInt();
    if (balance < price) return msg('Paran yetmiyor.');
    balance -= price;
    garage.add(GameCar.fromTemplate(c, price));
    xp += 10;
    setState(() {});
    await saveGame();
    msg('${c.brand} ${c.model} aldın: ${money(price)}');
  }

  Future<void> startScrapProject(CarTemplate c) async {
    final price = (c.basePrice * 0.18).toInt();
    if (projectCar != null) return msg('Zaten toplanan hurda aracın var.');
    if (balance < price) return msg('Paran yetmiyor.');

    balance -= price;
    projectCar = GameCar.fromTemplate(c, price)..isScrapProject = true;
    cart.clear();

    setState(() {});
    await saveGame();
    msg('Hurda ${c.brand} ${c.model} iskeleti alındı.');
  }

  int partCost(String part, String quality) {
    if (projectCar == null) return 0;
    final base = projectCar!.template.basePrice;
    if (quality == 'Orijinal') return (base * 0.10).toInt();
    if (quality == 'Çıkma') return (base * 0.055).toInt();
    return (base * 0.025).toInt();
  }

  int cartTotal() {
    int total = 0;
    cart.forEach((part, quality) {
      total += partCost(part, quality);
    });
    return total;
  }

  void selectPart(String part, String quality) {
    cart[part] = quality;
    setState(() {});
  }

  void cancelCart() {
    cart.clear();
    setState(() {});
    msg('Sepet iptal edildi.');
  }

  Future<void> confirmCart() async {
    if (projectCar == null) return;
    if (cart.isEmpty) return msg('Sepet boş.');

    final total = cartTotal();
    if (balance < total) return msg('Paran yetmiyor. Sepet: ${money(total)}');

    final car = projectCar!;
    balance -= total;

    cart.forEach((part, quality) {
      final base = car.template.basePrice;
      int valueAdd;
      int riskAdd;

      if (quality == 'Orijinal') {
        valueAdd = (base * 0.14).toInt();
        riskAdd = 0;
      } else if (quality == 'Çıkma') {
        valueAdd = (base * 0.075).toInt();
        riskAdd = 4;
      } else {
        valueAdd = (base * 0.04).toInt();
        riskAdd = 12;
      }

      final oldQuality = car.parts[part];
      if (oldQuality != null) {
        car.value -= (base * 0.04).toInt();
      }

      car.parts[part] = quality;
      car.value += valueAdd;
      car.fakeRisk += riskAdd;
    });

    xp += cart.length * 5;
    cart.clear();

    setState(() {});
    await saveGame();
    msg('Sepet onaylandı: ${money(total)}');
  }

  Future<void> finishProject() async {
    if (projectCar == null) return;

    final car = projectCar!;
    final missing = requiredParts.where((p) => !car.parts.containsKey(p)).toList();

    if (missing.isNotEmpty) {
      return msg('Eksik parçalar var: ${missing.join(", ")}');
    }

    car.isScrapProject = false;
    garage.add(car);
    projectCar = null;
    cart.clear();
    xp += 30;

    setState(() {});
    await saveGame();
    msg('Araç garaja eklendi.');
  }

  Future<void> sellCar(GameCar car) async {
    final caught = random.nextInt(100) < car.fakeRisk;
    int offer = car.value + random.nextInt(90000) - 30000;

    if (caught) offer = (offer * 0.72).toInt();

    balance += offer;
    garage.remove(car);
    xp += caught ? 3 : 20;

    setState(() {});
    await saveGame();

    msg(caught
        ? 'Ekspertizde çakma parça yakalandı. Satış: ${money(offer)}'
        : 'Araç satıldı: ${money(offer)}');
  }

  Future<void> reduceKm(GameCar car) async {
    const cost = 25000;
    if (balance < cost) return msg('Paran yetmiyor.');

    balance -= cost;
    car.km = max(60000, car.km - 60000);
    car.value += 45000;
    car.fakeRisk += 18;

    setState(() {});
    await saveGame();
    msg('KM düşürüldü. Risk arttı.');
  }

  Future<void> nextDay() async {
    day++;
    for (final car in garage) {
      final change = 0.92 + random.nextDouble() * 0.18;
      car.value = (car.value * change).toInt();
    }
    setState(() {});
    await saveGame();
    msg('Yeni gün başladı. Piyasa değişti.');
  }

  Future<void> resetGame() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    balance = 500000;
    xp = 0;
    day = 1;
    garage.clear();
    projectCar = null;
    cart.clear();
    setState(() {});
    msg('Oyun sıfırlandı.');
  }

  Widget card(Widget child) {
    return Card(
      color: Colors.white.withValues(alpha: 0.13),
      margin: const EdgeInsets.all(10),
      child: Padding(padding: const EdgeInsets.all(14), child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xff1b0066), Color(0xff6b35d8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 12),
                const Text(
                  'GARAJ KRALI',
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                ),
                Text('Gün $day • Bakiye: ${money(balance)} • XP: $xp'),
                Expanded(child: pages()[tab]),
                NavigationBar(
                  selectedIndex: tab,
                  onDestinationSelected: (i) => setState(() => tab = i),
                  destinations: const [
                    NavigationDestination(icon: Icon(Icons.store), label: 'Pazar'),
                    NavigationDestination(icon: Icon(Icons.garage), label: 'Garaj'),
                    NavigationDestination(icon: Icon(Icons.build), label: 'Hurdacı'),
                    NavigationDestination(icon: Icon(Icons.trending_up), label: 'Gün'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> pages() {
    return [
      marketPage(),
      garagePage(),
      scrapPage(),
      dayPage(),
    ];
  }

  Widget marketPage() {
    return ListView(
      children: cars.map((c) {
        return card(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${c.brand} ${c.model}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text('Yıl: ${c.year} • Ortalama: ${money(c.basePrice)}'),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () => buyMarketCar(c),
              child: const Text('Satın Al'),
            ),
          ],
        ));
      }).toList(),
    );
  }

  Widget garagePage() {
    if (garage.isEmpty) {
      return const Center(child: Text('Garaj boş', style: TextStyle(fontSize: 24)));
    }

    return ListView(
      children: garage.map((car) {
        return card(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${car.template.brand} ${car.template.model}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text('KM: ${car.km} • Değer: ${money(car.value)}'),
            Text('Risk: %${car.fakeRisk}'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ElevatedButton(
                  onPressed: () => sellCar(car),
                  child: const Text('Teklif Al / Sat'),
                ),
                ElevatedButton(
                  onPressed: () => reduceKm(car),
                  child: const Text('KM Düşür'),
                ),
              ],
            ),
          ],
        ));
      }).toList(),
    );
  }

  Widget scrapPage() {
    if (projectCar == null) {
      return ListView(
        children: cars.map((c) {
          return card(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hurda ${c.brand} ${c.model}',
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
              Text('İskelet fiyatı: ${money((c.basePrice * 0.18).toInt())}'),
              ElevatedButton(
                onPressed: () => startScrapProject(c),
                child: const Text('İskelet Al'),
              ),
            ],
          ));
        }).toList(),
      );
    }

    final car = projectCar!;
    return ListView(
      children: [
        card(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Toplanan Araç: ${car.template.brand} ${car.template.model}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text('Şu anki değer: ${money(car.value)}'),
            Text('Ekspertiz riski: %${car.fakeRisk}'),
            Text('Sepet tutarı: ${money(cartTotal())}',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ElevatedButton(
                  onPressed: confirmCart,
                  child: const Text('Sepeti Onayla'),
                ),
                ElevatedButton(
                  onPressed: cancelCart,
                  child: const Text('Sepeti Reddet'),
                ),
                ElevatedButton(
                  onPressed: finishProject,
                  child: const Text('Aracı Garaja Al'),
                ),
              ],
            ),
          ],
        )),
        ...requiredParts.map((p) {
          final installed = car.parts[p];
          final selected = cart[p];

          return card(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$p: ${selected != null ? "$selected seçildi" : installed ?? "Yok"}',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              if (installed != null && selected == null)
                Text('Takılı parça: $installed'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: [
                  qualityButton(p, 'Orijinal'),
                  qualityButton(p, 'Çıkma'),
                  qualityButton(p, 'Çakma'),
                ],
              ),
            ],
          ));
        }),
      ],
    );
  }

  Widget qualityButton(String part, String quality) {
    final selected = cart[part] == quality;
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: selected ? Colors.green : null,
      ),
      onPressed: () => selectPart(part, quality),
      child: Text('$quality ${money(partCost(part, quality))}'),
    );
  }

  Widget dayPage() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ElevatedButton(
            onPressed: nextDay,
            child: const Text('Yeni Güne Geç / Piyasayı Değiştir'),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: resetGame,
            child: const Text('Oyunu Sıfırla'),
          ),
        ],
      ),
    );
  }
}

class CarTemplate {
  final String brand;
  final String model;
  final int year;
  final int basePrice;

  CarTemplate(this.brand, this.model, this.year, this.basePrice);
}

class GameCar {
  final CarTemplate template;
  int buyPrice;
  int value;
  int km;
  int fakeRisk = 0;
  bool isScrapProject = false;
  Map<String, String> parts = {};

  GameCar(this.template, this.buyPrice, this.value, this.km);

  factory GameCar.fromTemplate(CarTemplate t, int price) {
    return GameCar(t, price, price, 90000 + Random().nextInt(220000));
  }

  Map<String, dynamic> toJson() {
    return {
      'brand': template.brand,
      'model': template.model,
      'buyPrice': buyPrice,
      'value': value,
      'km': km,
      'fakeRisk': fakeRisk,
      'isScrapProject': isScrapProject,
      'parts': parts,
    };
  }

  factory GameCar.fromJson(
    Map<String, dynamic> json,
    CarTemplate Function(String brand, String model) findTemplate,
  ) {
    final template = findTemplate(json['brand'], json['model']);
    final car = GameCar(
      template,
      json['buyPrice'] ?? template.basePrice,
      json['value'] ?? template.basePrice,
      json['km'] ?? 150000,
    );
    car.fakeRisk = json['fakeRisk'] ?? 0;
    car.isScrapProject = json['isScrapProject'] ?? false;
    car.parts = Map<String, String>.from(json['parts'] ?? {});
    return car;
  }
}
