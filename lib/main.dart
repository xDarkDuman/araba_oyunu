import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'data/game_data.dart';

void main() {
  runApp(const GarajKraliApp());
}

class GarajKraliApp extends StatefulWidget {
  const GarajKraliApp({super.key});

  @override
  State<GarajKraliApp> createState() => _GarajKraliAppState();
}

class _GarajKraliAppState extends State<GarajKraliApp> {
  int balance = 500000;
  int xp = 0;
  int reputation = 10;
  int day = 1;
  int page = 0;

  String marketMood = 'Normal Piyasa';
  double economyRate = 1.0;

  final random = Random();

  final List<GameCar> garage = [];
  final List<GameCar> listedCars = [];
  final List<PartItem> depot = [];
  final List<MarketListing> listings = [];
  final List<GameCar> abandonedCars = [];

  GameCar? selectedCar;
  GameCar? scrapProject;

  final Map<String, String> scrapCart = {};

  @override
  void initState() {
    super.initState();
    loadGame();
    generateWorld();
  }

  String money(int v) {
    return '${v.toString().replaceAllMapped(RegExp(r"(\d)(?=(\d{3})+(?!\d))"), (m) => "${m[1]}.")} TL';
  }

  CarTemplate findTemplate(String brand, String model) {
    return carDatabase.firstWhere(
      (c) => c.brand == brand && c.model == model,
      orElse: () => carDatabase.first,
    );
  }

  void msg(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> saveGame() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setInt('balance', balance);
    await prefs.setInt('xp', xp);
    await prefs.setInt('reputation', reputation);
    await prefs.setInt('day', day);
    await prefs.setDouble('economyRate', economyRate);
    await prefs.setString('marketMood', marketMood);

    await prefs.setString(
      'garage',
      jsonEncode(garage.map((e) => e.toJson()).toList()),
    );

    await prefs.setString(
      'listedCars',
      jsonEncode(listedCars.map((e) => e.toJson()).toList()),
    );

    await prefs.setString(
      'depot',
      jsonEncode(depot.map((e) => e.toJson()).toList()),
    );

    if (selectedCar != null) {
      await prefs.setString('selectedCar', jsonEncode(selectedCar!.toJson()));
    } else {
      await prefs.remove('selectedCar');
    }

    if (scrapProject != null) {
      await prefs.setString('scrapProject', jsonEncode(scrapProject!.toJson()));
    } else {
      await prefs.remove('scrapProject');
    }
  }

  Future<void> loadGame() async {
    final prefs = await SharedPreferences.getInstance();

    balance = prefs.getInt('balance') ?? 500000;
    xp = prefs.getInt('xp') ?? 0;
    reputation = prefs.getInt('reputation') ?? 10;
    day = prefs.getInt('day') ?? 1;
    economyRate = prefs.getDouble('economyRate') ?? 1.0;
    marketMood = prefs.getString('marketMood') ?? 'Normal Piyasa';

    garage.clear();
    final garageText = prefs.getString('garage');
    if (garageText != null) {
      final list = jsonDecode(garageText) as List;
      for (final item in list) {
        garage.add(GameCar.fromJson(item, findTemplate));
      }
    }

    listedCars.clear();
    final listedText = prefs.getString('listedCars');
    if (listedText != null) {
      final list = jsonDecode(listedText) as List;
      for (final item in list) {
        listedCars.add(GameCar.fromJson(item, findTemplate));
      }
    }

    depot.clear();
    final depotText = prefs.getString('depot');
    if (depotText != null) {
      final list = jsonDecode(depotText) as List;
      for (final item in list) {
        depot.add(PartItem.fromJson(item));
      }
    }

    final selectedText = prefs.getString('selectedCar');
    if (selectedText != null) {
      selectedCar = GameCar.fromJson(jsonDecode(selectedText), findTemplate);
    }

    final scrapText = prefs.getString('scrapProject');
    if (scrapText != null) {
      scrapProject = GameCar.fromJson(jsonDecode(scrapText), findTemplate);
    }

    setState(() {});
  }

  void generateWorld() {
    generateListings();
    generateAbandonedCars();
  }

  void generateListings() {
    listings.clear();

    final shuffled = [...carDatabase]..shuffle();

    for (final car in shuffled.take(12)) {
      final seller = sellerTypes[random.nextInt(sellerTypes.length)];
      final mood = 0.88 + random.nextDouble() * 0.30;
      final price = (car.basePrice * economyRate * mood).toInt();

      int difficulty = 70;
      if (seller == 'Acil Satıcı') difficulty = 50;
      if (seller == 'Tok Satıcı') difficulty = 95;
      if (seller == 'Galerici') difficulty = 85;

      listings.add(
        MarketListing(
          car: car,
          askingPrice: price,
          sellerType: seller,
          acceptDifficulty: difficulty,
        ),
      );
    }
  }

  void generateAbandonedCars() {
    abandonedCars.clear();

    final shuffled = [...carDatabase]..shuffle();

    for (final template in shuffled.take(8)) {
      final price = (template.basePrice * (0.10 + random.nextDouble() * 0.22))
          .toInt();

      abandonedCars.add(
        GameCar(
          template: template,
          buyPrice: price,
          value: price,
          km: 250000 + random.nextInt(380000),
          fakeRisk: random.nextInt(25),
          motor: 5 + random.nextInt(35),
          gearbox: 10 + random.nextInt(40),
          body: 5 + random.nextInt(45),
          interior: 10 + random.nextInt(45),
          paint: 5 + random.nextInt(40),
          abandoned: true,
        ),
      );
    }
  }

  Future<void> makeOffer(MarketListing listing, double ratio) async {
    final offer = (listing.askingPrice * ratio).toInt();

    if (balance < offer) {
      msg('Paran yetmiyor.');
      return;
    }

    int chance = 20;
    if (ratio >= 1.0) {
      chance = 92;
    } else if (ratio >= 0.9) {
      chance = 72;
    } else if (ratio >= 0.8) {
      chance = 48;
    }

    chance += reputation;
    chance -= (listing.acceptDifficulty - 70);

    if (random.nextInt(100) >= chance) {
      reputation = max(0, reputation - 1);
      setState(() {});
      await saveGame();
      msg('Satıcı reddetti: ${money(offer)}');
      return;
    }

    balance -= offer;

    final car = GameCar(
      template: listing.car,
      buyPrice: offer,
      value: (listing.car.basePrice * economyRate).toInt(),
      km: 70000 + random.nextInt(260000),
      motor: 50 + random.nextInt(45),
      gearbox: 50 + random.nextInt(45),
      body: 40 + random.nextInt(55),
      interior: 40 + random.nextInt(55),
      paint: 35 + random.nextInt(60),
    );

    garage.add(car);
    listings.remove(listing);
    selectedCar = car;
    xp += 15;
    reputation += 1;

    setState(() {});
    await saveGame();
    msg('Teklif kabul edildi. Araç garaja geldi.');
  }

  Future<void> buyAbandoned(GameCar car) async {
    if (balance < car.buyPrice) {
      msg('Paran yetmiyor.');
      return;
    }

    balance -= car.buyPrice;
    abandonedCars.remove(car);
    garage.add(car);
    selectedCar = car;
    xp += 20;

    setState(() {});
    await saveGame();
    msg('Terk edilmiş araç garaja alındı.');
  }

  int partPrice(CarTemplate car, String partName, String quality) {
    double rate = 0.03;

    if (partName == 'Motor') rate = 0.12;
    if (partName == 'Şanzıman') rate = 0.09;
    if (partName == 'Boya') rate = 0.06;
    if (partName == 'Jant') rate = 0.05;

    if (quality == 'Orijinal') rate *= 1.45;
    if (quality == 'Çıkma') rate *= 0.82;
    if (quality == 'Çakma') rate *= 0.42;

    return (car.basePrice * rate).toInt();
  }

  Future<void> buyPart(CarTemplate car, String part, String quality) async {
    final price = partPrice(car, part, quality);

    if (balance < price) {
      msg('Paran yetmiyor.');
      return;
    }

    balance -= price;
    depot.add(
      PartItem(name: part, carModel: car.model, quality: quality, price: price),
    );

    setState(() {});
    await saveGame();
    msg('$part depoya alındı: $quality');
  }

  Future<void> installPartFromDepot(GameCar car, PartItem item) async {
    car.parts[item.name] = item.quality;
    depot.remove(item);

    int qualityPoint = 10;
    int risk = 0;

    if (item.quality == 'Orijinal') {
      qualityPoint = 25;
    } else if (item.quality == 'Çıkma') {
      qualityPoint = 15;
      risk = 4;
    } else {
      qualityPoint = 7;
      risk = 12;
    }

    if (item.name == 'Motor') car.motor = min(100, car.motor + qualityPoint);
    if (item.name == 'Şanzıman')
      car.gearbox = min(100, car.gearbox + qualityPoint);
    if (item.name == 'Kaput' ||
        item.name == 'Sol Kapı' ||
        item.name == 'Sağ Kapı' ||
        item.name == 'Tampon') {
      car.body = min(100, car.body + qualityPoint);
    }
    if (item.name == 'İç Döşeme')
      car.interior = min(100, car.interior + qualityPoint);
    if (item.name == 'Boya') car.paint = min(100, car.paint + qualityPoint);
    if (item.name == 'Farlar' || item.name == 'Jant') {
      car.body = min(100, car.body + 8);
    }

    car.fakeRisk += risk;
    car.value += (item.price * 1.45).toInt();

    setState(() {});
    await saveGame();
    msg('${item.name} takıldı.');
  }

  Future<void> repairCar(GameCar car, String type) async {
    int cost = 0;

    if (type == 'Motor Bakımı') cost = 25000;
    if (type == 'Kaporta Düzelt') cost = 30000;
    if (type == 'Boya Cila') cost = 20000;
    if (type == 'İç Temizlik') cost = 15000;

    if (balance < cost) {
      msg('Paran yetmiyor.');
      return;
    }

    balance -= cost;

    if (type == 'Motor Bakımı') car.motor = min(100, car.motor + 12);
    if (type == 'Kaporta Düzelt') car.body = min(100, car.body + 12);
    if (type == 'Boya Cila') car.paint = min(100, car.paint + 12);
    if (type == 'İç Temizlik') car.interior = min(100, car.interior + 12);

    car.value += (cost * 1.55).toInt();
    xp += 4;

    setState(() {});
    await saveGame();
    msg('$type yapıldı.');
  }

  Future<void> reduceKm(GameCar car) async {
    const cost = 35000;

    if (balance < cost) {
      msg('Paran yetmiyor.');
      return;
    }

    balance -= cost;
    car.km = max(45000, car.km - 90000);
    car.value += 65000;
    car.fakeRisk += 22;
    reputation = max(0, reputation - 1);

    setState(() {});
    await saveGame();
    msg('KM düşürüldü. Risk arttı.');
  }

  Future<void> listCar(GameCar car) async {
    garage.remove(car);
    listedCars.add(car);
    if (selectedCar == car) selectedCar = null;

    setState(() {});
    await saveGame();
    msg('Araç satışa çıkarıldı.');
  }

  Future<void> unlistCar(GameCar car) async {
    listedCars.remove(car);
    garage.add(car);

    setState(() {});
    await saveGame();
    msg('Araç ilandan kaldırıldı.');
  }

  Future<void> acceptSale(GameCar car, int amount) async {
    listedCars.remove(car);
    balance += amount;

    final caught = random.nextInt(100) < car.fakeRisk;
    if (caught) {
      reputation = max(0, reputation - 5);
      msg('Ekspertizde risk yakalandı. İtibar düştü.');
    } else {
      reputation += 2;
      xp += 25;
      msg('Araç satıldı: ${money(amount)}');
    }

    setState(() {});
    await saveGame();
  }

  List<CustomerOffer> createOffers(GameCar car) {
    final list = <CustomerOffer>[];

    for (int i = 0; i < 3; i++) {
      final name = customerNames[random.nextInt(customerNames.length)];
      final type = customerTypes[random.nextInt(customerTypes.length)];

      double rate = 0.82 + random.nextDouble() * 0.30;

      if (type == 'Galerici') rate -= 0.10;
      if (type == 'Koleksiyoncu' && car.template.rarity != 'Yaygın')
        rate += 0.18;
      if (type == 'Aile' && car.score > 75) rate += 0.08;
      if (type == 'Öğrenci') rate -= 0.12;

      list.add(
        CustomerOffer(
          name: name,
          type: type,
          amount: (car.value * rate).toInt(),
        ),
      );
    }

    list.sort((a, b) => b.amount.compareTo(a.amount));
    return list;
  }

  Future<void> startScrapProject(CarTemplate template) async {
    final price = (template.basePrice * 0.16).toInt();

    if (scrapProject != null) {
      msg('Zaten toplanan bir hurda aracın var.');
      return;
    }

    if (balance < price) {
      msg('Paran yetmiyor.');
      return;
    }

    balance -= price;
    scrapProject = GameCar(
      template: template,
      buyPrice: price,
      value: price,
      km: 180000 + random.nextInt(280000),
      motor: 5,
      gearbox: 10,
      body: 5,
      interior: 10,
      paint: 5,
      isScrapProject: true,
    );

    scrapCart.clear();
    setState(() {});
    await saveGame();
    msg('Hurda iskelet alındı.');
  }

  int scrapCartTotal() {
    int total = 0;
    scrapCart.forEach((part, quality) {
      total += partPrice(scrapProject!.template, part, quality);
    });
    return total;
  }

  void selectScrapPart(String part, String quality) {
    scrapCart[part] = quality;
    setState(() {});
  }

  Future<void> confirmScrapCart() async {
    if (scrapProject == null) return;

    if (scrapCart.isEmpty) {
      msg('Sepet boş.');
      return;
    }

    final total = scrapCartTotal();

    if (balance < total) {
      msg('Paran yetmiyor. Sepet: ${money(total)}');
      return;
    }

    balance -= total;

    scrapCart.forEach((part, quality) {
      final price = partPrice(scrapProject!.template, part, quality);
      scrapProject!.parts[part] = quality;
      scrapProject!.value += (price * 1.5).toInt();

      if (quality == 'Çıkma') scrapProject!.fakeRisk += 4;
      if (quality == 'Çakma') scrapProject!.fakeRisk += 12;

      if (part == 'Motor')
        scrapProject!.motor = min(100, scrapProject!.motor + 25);
      if (part == 'Şanzıman')
        scrapProject!.gearbox = min(100, scrapProject!.gearbox + 22);
      if (part == 'Kaput' ||
          part == 'Sol Kapı' ||
          part == 'Sağ Kapı' ||
          part == 'Tampon') {
        scrapProject!.body = min(100, scrapProject!.body + 18);
      }
      if (part == 'İç Döşeme')
        scrapProject!.interior = min(100, scrapProject!.interior + 22);
      if (part == 'Boya')
        scrapProject!.paint = min(100, scrapProject!.paint + 25);
      if (part == 'Farlar' || part == 'Jant') {
        scrapProject!.body = min(100, scrapProject!.body + 10);
      }
    });

    scrapCart.clear();
    setState(() {});
    await saveGame();
    msg('Sepet onaylandı. Parçalar takıldı.');
  }

  Future<void> finishScrapProject() async {
    if (scrapProject == null) return;

    final missing = requiredParts
        .where((p) => !scrapProject!.parts.containsKey(p))
        .toList();

    if (missing.isNotEmpty) {
      msg('Eksik parçalar var: ${missing.join(", ")}');
      return;
    }

    scrapProject!.isScrapProject = false;
    garage.add(scrapProject!);
    selectedCar = scrapProject;
    scrapProject = null;
    scrapCart.clear();
    xp += 40;

    setState(() {});
    await saveGame();
    msg('Toplanan araç garaja alındı.');
  }

  Future<void> nextDay() async {
    day++;

    final moods = [
      ['Durgun Piyasa', 0.94],
      ['Normal Piyasa', 1.0],
      ['Hareketli Piyasa', 1.08],
      ['Koleksiyon Araçları Yükselişte', 1.12],
      ['Parça Fiyatları Arttı', 0.98],
    ];

    final mood = moods[random.nextInt(moods.length)];
    marketMood = mood[0] as String;
    economyRate = mood[1] as double;

    for (final car in garage) {
      car.value = (car.value * (0.96 + random.nextDouble() * 0.12)).toInt();
    }

    for (final car in listedCars) {
      car.value = (car.value * (0.96 + random.nextDouble() * 0.12)).toInt();
    }

    generateWorld();
    setState(() {});
    await saveGame();
    msg('Yeni gün başladı: $marketMood');
  }

  Future<void> resetGame() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    balance = 500000;
    xp = 0;
    reputation = 10;
    day = 1;
    page = 0;
    economyRate = 1.0;
    marketMood = 'Normal Piyasa';

    garage.clear();
    listedCars.clear();
    depot.clear();
    scrapProject = null;
    selectedCar = null;
    scrapCart.clear();

    generateWorld();
    setState(() {});
    msg('Oyun sıfırlandı.');
  }

  Widget bg({required Widget child}) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xff09001c), Color(0xff20103a), Color(0xff5b21b6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: child,
    );
  }

  Widget panel(Widget child) {
    return Card(
      color: Colors.black.withValues(alpha: 0.35),
      margin: const EdgeInsets.all(10),
      child: Padding(padding: const EdgeInsets.all(14), child: child),
    );
  }

  TextStyle get titleStyle {
    return const TextStyle(fontSize: 21, fontWeight: FontWeight.bold);
  }

  @override
  Widget build(BuildContext context) {
    final selectedText = selectedCar == null
        ? 'Seçili araç yok'
        : '${selectedCar!.template.brand} ${selectedCar!.template.model} seçili';

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(
        body: bg(
          child: SafeArea(
            child: Column(
              children: [
                panel(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'HASAN MOTORS',
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Gün $day • ${money(balance)} • XP $xp • İtibar $reputation',
                      ),
                      Text('Piyasa: $marketMood'),
                      Text(selectedText),
                    ],
                  ),
                ),
                Expanded(child: pages()[page]),
                NavigationBar(
                  selectedIndex: page,
                  onDestinationSelected: (i) => setState(() => page = i),
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.home),
                      label: 'Garaj',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.handshake),
                      label: 'Pazar',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.sell),
                      label: 'Satış',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.build),
                      label: 'Tamir',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.computer),
                      label: 'PC',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.warehouse),
                      label: 'Hurda',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.house_siding),
                      label: 'Terk',
                    ),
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
      garagePage(),
      marketPage(),
      salesPage(),
      repairPage(),
      pcPage(),
      scrapPage(),
      abandonedPage(),
    ];
  }

  Widget garagePage() {
    if (garage.isEmpty) {
      return const Center(
        child: Text(
          'Garaj boş. Pazardan teklif ver veya terk edilmiş araç al.',
          textAlign: TextAlign.center,
        ),
      );
    }

    return ListView(
      children: garage.map((car) {
        final isSelected = selectedCar == car;
        return panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${car.template.brand} ${car.template.model}',
                style: titleStyle,
              ),
              Text('KM: ${car.km} • Değer: ${money(car.value)}'),
              Text(
                'Puan: ${car.score}/100 • Kâr: ${money(car.profit)} • Risk: %${car.fakeRisk}',
              ),
              if (isSelected) const Text('✅ Bu araç seçili'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      selectedCar = car;
                      setState(() {});
                      saveGame();
                      msg('Araç seçildi.');
                    },
                    child: const Text('Seç'),
                  ),
                  ElevatedButton(
                    onPressed: () => listCar(car),
                    child: const Text('Satışa Çıkar'),
                  ),
                  ElevatedButton(
                    onPressed: () => showCarReport(car),
                    child: const Text('Değerlendir'),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget marketPage() {
    return ListView(
      children: [
        panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Araç Pazarı', style: titleStyle),
              const Text(
                'Satın al yok. Teklif ver, satıcı kabul ederse araç garaja gelir.',
              ),
            ],
          ),
        ),
        ...listings.map((listing) {
          return panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${listing.car.brand} ${listing.car.model}',
                  style: titleStyle,
                ),
                Text(
                  '${listing.car.year} • ${listing.car.category} • ${listing.car.rarity}',
                ),
                Text(
                  'İstenen: ${money(listing.askingPrice)} • Satıcı: ${listing.sellerType}',
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    ElevatedButton(
                      onPressed: () => makeOffer(listing, 0.7),
                      child: const Text('%70'),
                    ),
                    ElevatedButton(
                      onPressed: () => makeOffer(listing, 0.8),
                      child: const Text('%80'),
                    ),
                    ElevatedButton(
                      onPressed: () => makeOffer(listing, 0.9),
                      child: const Text('%90'),
                    ),
                    ElevatedButton(
                      onPressed: () => makeOffer(listing, 1.0),
                      child: const Text('%100'),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget salesPage() {
    if (listedCars.isEmpty) {
      return const Center(
        child: Text('Satışta araç yok. Garajdan Satışa Çıkar butonuna bas.'),
      );
    }

    return ListView(
      children: listedCars.map((car) {
        final offers = createOffers(car);

        return panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${car.template.brand} ${car.template.model}',
                style: titleStyle,
              ),
              Text('İlan değeri: ${money(car.value)} • Risk: %${car.fakeRisk}'),
              const SizedBox(height: 8),
              ...offers.map((offer) {
                return ListTile(
                  title: Text('${offer.name} (${offer.type})'),
                  subtitle: Text('Teklif: ${money(offer.amount)}'),
                  trailing: ElevatedButton(
                    onPressed: () => acceptSale(car, offer.amount),
                    child: const Text('Sat'),
                  ),
                );
              }),
              ElevatedButton(
                onPressed: () => unlistCar(car),
                child: const Text('İlandan Kaldır'),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget repairPage() {
    if (selectedCar == null) {
      return const Center(child: Text('Tamir için garajdan araç seç.'));
    }

    final car = selectedCar!;
    final availableParts = depot
        .where((p) => p.carModel == car.template.model)
        .toList();

    return ListView(
      children: [
        panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tamirhane: ${car.template.brand} ${car.template.model}',
                style: titleStyle,
              ),
              Text(
                'Motor ${car.motor} • Şanzıman ${car.gearbox} • Kaporta ${car.body}',
              ),
              Text(
                'İç ${car.interior} • Boya ${car.paint} • Risk %${car.fakeRisk}',
              ),
              Text('Değer: ${money(car.value)}'),
            ],
          ),
        ),
        panel(
          Wrap(
            spacing: 8,
            children: [
              ElevatedButton(
                onPressed: () => repairCar(car, 'Motor Bakımı'),
                child: const Text('Motor Bakımı'),
              ),
              ElevatedButton(
                onPressed: () => repairCar(car, 'Kaporta Düzelt'),
                child: const Text('Kaporta'),
              ),
              ElevatedButton(
                onPressed: () => repairCar(car, 'Boya Cila'),
                child: const Text('Boya Cila'),
              ),
              ElevatedButton(
                onPressed: () => repairCar(car, 'İç Temizlik'),
                child: const Text('İç Temizlik'),
              ),
              ElevatedButton(
                onPressed: () => reduceKm(car),
                child: const Text('KM Düşür'),
              ),
            ],
          ),
        ),
        panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Depodaki Uyumlu Parçalar', style: titleStyle),
              if (availableParts.isEmpty)
                const Text('Bu araca uygun parça yok. PC Marketten al.'),
              ...availableParts.map((p) {
                return ListTile(
                  title: Text('${p.name} • ${p.quality}'),
                  subtitle: Text(money(p.price)),
                  trailing: ElevatedButton(
                    onPressed: () => installPartFromDepot(car, p),
                    child: const Text('Tak'),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget pcPage() {
    return ListView(
      children: [
        panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Garaj PC / Market', style: titleStyle),
              const Text(
                'Parça al. Parçalar depoya gider, tamirhanede takılır.',
              ),
            ],
          ),
        ),
        ...carDatabase.take(12).map((car) {
          return panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${car.brand} ${car.model}', style: titleStyle),
                Text('${car.category} • ${car.rarity}'),
                Wrap(
                  spacing: 6,
                  children: [
                    ElevatedButton(
                      onPressed: () => buyPart(car, 'Motor', 'Çıkma'),
                      child: const Text('Motor'),
                    ),
                    ElevatedButton(
                      onPressed: () => buyPart(car, 'Kaput', 'Çıkma'),
                      child: const Text('Kaput'),
                    ),
                    ElevatedButton(
                      onPressed: () => buyPart(car, 'Farlar', 'Çıkma'),
                      child: const Text('Far'),
                    ),
                    ElevatedButton(
                      onPressed: () => buyPart(car, 'Jant', 'Çıkma'),
                      child: const Text('Jant'),
                    ),
                    ElevatedButton(
                      onPressed: () => buyPart(car, 'Boya', 'Çıkma'),
                      child: const Text('Boya'),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
        panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Depo', style: titleStyle),
              Text(
                depot.isEmpty
                    ? 'Depo boş.'
                    : 'Depoda ${depot.length} parça var.',
              ),
              ...depot
                  .take(30)
                  .map(
                    (p) => Text(
                      '${p.carModel} ${p.name} • ${p.quality} • ${money(p.price)}',
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  Widget scrapPage() {
    if (scrapProject == null) {
      return ListView(
        children: [
          panel(Text('Hurdalık', style: titleStyle)),
          ...carDatabase.take(14).map((car) {
            final price = (car.basePrice * 0.16).toInt();
            return panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hurda ${car.brand} ${car.model}', style: titleStyle),
                  Text('İskelet: ${money(price)}'),
                  ElevatedButton(
                    onPressed: () => startScrapProject(car),
                    child: const Text('İskelet Al'),
                  ),
                ],
              ),
            );
          }),
        ],
      );
    }

    final car = scrapProject!;

    return ListView(
      children: [
        panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Toplanan: ${car.template.brand} ${car.template.model}',
                style: titleStyle,
              ),
              Text('Sepet: ${money(scrapCartTotal())}'),
              Text('Risk: %${car.fakeRisk} • Değer: ${money(car.value)}'),
              Wrap(
                spacing: 8,
                children: [
                  ElevatedButton(
                    onPressed: confirmScrapCart,
                    child: const Text('Sepeti Onayla'),
                  ),
                  ElevatedButton(
                    onPressed: () => setState(() => scrapCart.clear()),
                    child: const Text('Sepeti Sil'),
                  ),
                  ElevatedButton(
                    onPressed: finishScrapProject,
                    child: const Text('Garaja Al'),
                  ),
                ],
              ),
            ],
          ),
        ),
        ...requiredParts.map((part) {
          final selected = scrapCart[part];
          final installed = car.parts[part];

          return panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$part: ${selected != null ? "$selected seçildi" : installed ?? "Yok"}',
                  style: titleStyle,
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    ElevatedButton(
                      onPressed: () => selectScrapPart(part, 'Orijinal'),
                      child: Text(
                        'Orijinal ${money(partPrice(car.template, part, 'Orijinal'))}',
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => selectScrapPart(part, 'Çıkma'),
                      child: Text(
                        'Çıkma ${money(partPrice(car.template, part, 'Çıkma'))}',
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => selectScrapPart(part, 'Çakma'),
                      child: Text(
                        'Çakma ${money(partPrice(car.template, part, 'Çakma'))}',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget abandonedPage() {
    return ListView(
      children: [
        panel(Text('Terk Edilmişler', style: titleStyle)),
        ...abandonedCars.map((car) {
          return panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${car.template.brand} ${car.template.model}',
                  style: titleStyle,
                ),
                Text('Fiyat: ${money(car.buyPrice)} • KM: ${car.km}'),
                Text(
                  'Motor ${car.motor}/100 • Kaporta ${car.body}/100 • Boya ${car.paint}/100',
                ),
                Text('Risk: %${car.fakeRisk}'),
                ElevatedButton(
                  onPressed: () => buyAbandoned(car),
                  child: const Text('Satın Al'),
                ),
              ],
            ),
          );
        }),
        panel(
          ElevatedButton(
            onPressed: () {
              generateAbandonedCars();
              setState(() {});
            },
            child: const Text('Yeni Terk Edilmişleri Ara'),
          ),
        ),
        panel(
          ElevatedButton(
            onPressed: nextDay,
            child: const Text('Yeni Güne Geç'),
          ),
        ),
        panel(
          ElevatedButton(
            onPressed: resetGame,
            child: const Text('Oyunu Sıfırla'),
          ),
        ),
      ],
    );
  }

  void showCarReport(GameCar car) {
    showDialog(
      context: context,
      builder: (_) {
        String advice = 'Araç satılabilir durumda.';
        if (car.motor < 60) advice = 'Motor bakımı yaparsan değer artar.';
        if (car.body < 55) advice = 'Kaporta kötü, tamirhaneye götür.';
        if (car.fakeRisk > 30)
          advice = 'Risk yüksek, ekspertizde yakalanabilir.';

        return AlertDialog(
          title: Text('${car.template.brand} ${car.template.model}'),
          content: Text(
            'Alış: ${money(car.buyPrice)}\n'
            'Değer: ${money(car.value)}\n'
            'Kâr: ${money(car.profit)}\n\n'
            'Motor: ${car.motor}/100\n'
            'Şanzıman: ${car.gearbox}/100\n'
            'Kaporta: ${car.body}/100\n'
            'İç: ${car.interior}/100\n'
            'Boya: ${car.paint}/100\n\n'
            'Genel Puan: ${car.score}/100\n'
            'Risk: %${car.fakeRisk}\n\n'
            'Yorum: $advice',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kapat'),
            ),
          ],
        );
      },
    );
  }
}
