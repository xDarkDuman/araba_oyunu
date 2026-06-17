import 'dart:math';
import 'package:flutter/material.dart';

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
  final random = Random();

  final List<GameCar> garage = [];
  GameCar? projectCar;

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

  int tab = 0;

  String money(int v) => '${v.toString().replaceAllMapped(RegExp(r"(\d)(?=(\d{3})+(?!\d))"), (m) => "${m[1]}.")} TL';

  void buyMarketCar(CarTemplate c) {
    final price = (c.basePrice * (0.85 + random.nextDouble() * 0.3)).toInt();
    if (balance < price) return msg('Paran yetmiyor.');
    balance -= price;
    garage.add(GameCar.fromTemplate(c, price));
    xp += 10;
    setState(() {});
    msg('${c.brand} ${c.model} aldın: ${money(price)}');
  }

  void startScrapProject(CarTemplate c) {
    final price = (c.basePrice * 0.18).toInt();
    if (projectCar != null) return msg('Zaten toplanan bir hurda aracın var.');
    if (balance < price) return msg('Paran yetmiyor.');
    balance -= price;
    projectCar = GameCar.fromTemplate(c, price)..isScrapProject = true;
    setState(() {});
    msg('Hurda ${c.brand} ${c.model} iskeleti alındı.');
  }

  void installPart(String part, String quality) {
    if (projectCar == null) return;
    final car = projectCar!;
    final base = car.template.basePrice;

    int cost;
    int valueAdd;
    int riskAdd;

    if (quality == 'Orijinal') {
      cost = (base * 0.10).toInt();
      valueAdd = (base * 0.14).toInt();
      riskAdd = 0;
    } else if (quality == 'Çıkma') {
      cost = (base * 0.055).toInt();
      valueAdd = (base * 0.075).toInt();
      riskAdd = 4;
    } else {
      cost = (base * 0.025).toInt();
      valueAdd = (base * 0.04).toInt();
      riskAdd = 12;
    }

    if (balance < cost) return msg('Paran yetmiyor.');
    balance -= cost;
    car.parts[part] = quality;
    car.value += valueAdd;
    car.fakeRisk += riskAdd;
    xp += 5;
    setState(() {});
    msg('$part takıldı: $quality');
  }

  void finishProject() {
    if (projectCar == null) return;
    final car = projectCar!;
    final missing = requiredParts.where((p) => !car.parts.containsKey(p)).toList();
    if (missing.isNotEmpty) return msg('Eksik parçalar var: ${missing.join(", ")}');
    car.isScrapProject = false;
    garage.add(car);
    projectCar = null;
    xp += 30;
    setState(() {});
    msg('Araç garaja eklendi.');
  }

  void sellCar(GameCar car) {
    final caught = random.nextInt(100) < car.fakeRisk;
    int offer = car.value + random.nextInt(90000) - 30000;
    if (caught) offer = (offer * 0.72).toInt();

    balance += offer;
    garage.remove(car);
    xp += caught ? 3 : 20;
    setState(() {});
    msg(caught ? 'Ekspertizde çakma parça yakalandı. Satış: ${money(offer)}' : 'Araç satıldı: ${money(offer)}');
  }

  void reduceKm(GameCar car) {
    final cost = 25000;
    if (balance < cost) return msg('Paran yetmiyor.');
    balance -= cost;
    car.km = max(60000, car.km - 60000);
    car.value += 45000;
    car.fakeRisk += 18;
    setState(() {});
    msg('KM düşürüldü. Risk arttı.');
  }

  void nextDay() {
    day++;
    for (final car in garage) {
      final change = 0.92 + random.nextDouble() * 0.18;
      car.value = (car.value * change).toInt();
    }
    setState(() {});
    msg('Yeni gün başladı. Piyasa değişti.');
  }

  void msg(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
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
                Text('GARaj KRALI', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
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

  List<Widget> pages() => [
        marketPage(),
        garagePage(),
        scrapPage(),
        Center(child: ElevatedButton(onPressed: nextDay, child: const Text('Yeni Güne Geç / Piyasayı Değiştir'))),
      ];

  Widget card(Widget child) => Card(
        color: Colors.white.withOpacity(0.13),
        margin: const EdgeInsets.all(10),
        child: Padding(padding: const EdgeInsets.all(14), child: child),
      );

  Widget marketPage() => ListView(
        children: cars.map((c) => card(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${c.brand} ${c.model}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text('Yıl: ${c.year} • Ortalama: ${money(c.basePrice)}'),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: () => buyMarketCar(c), child: const Text('Satın Al')),
          ],
        ))).toList(),
      );

  Widget garagePage() => garage.isEmpty
      ? const Center(child: Text('Garaj boş', style: TextStyle(fontSize: 24)))
      : ListView(
          children: garage.map((car) => card(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${car.template.brand} ${car.template.model}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              Text('KM: ${car.km} • Değer: ${money(car.value)}'),
              Text('Risk: %${car.fakeRisk}'),
              Wrap(spacing: 8, children: [
                ElevatedButton(onPressed: () => sellCar(car), child: const Text('Teklif Al / Sat')),
                ElevatedButton(onPressed: () => reduceKm(car), child: const Text('KM Düşür')),
              ]),
            ],
          ))).toList(),
        );

  Widget scrapPage() {
    if (projectCar == null) {
      return ListView(
        children: cars.map((c) => card(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hurda ${c.brand} ${c.model}', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
            Text('İskelet fiyatı: ${money((c.basePrice * 0.18).toInt())}'),
            ElevatedButton(onPressed: () => startScrapProject(c), child: const Text('İskelet Al')),
          ],
        ))).toList(),
      );
    }

    final car = projectCar!;
    return ListView(
      children: [
        card(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Toplanan Araç: ${car.template.brand} ${car.template.model}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text('Şu anki değer: ${money(car.value)}'),
            Text('Ekspertiz riski: %${car.fakeRisk}'),
            const SizedBox(height: 10),
            ElevatedButton(onPressed: finishProject, child: const Text('Aracı Garaja Al')),
          ],
        )),
        ...requiredParts.map((p) {
          final q = car.parts[p];
          return card(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$p: ${q ?? "Yok"}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              Wrap(spacing: 6, children: [
                ElevatedButton(onPressed: () => installPart(p, 'Orijinal'), child: const Text('Orijinal')),
                ElevatedButton(onPressed: () => installPart(p, 'Çıkma'), child: const Text('Çıkma')),
                ElevatedButton(onPressed: () => installPart(p, 'Çakma'), child: const Text('Çakma')),
              ]),
            ],
          ));
        }),
      ],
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
}
