import '../models.dart';

final List<CarTemplate> carDatabase = [
  CarTemplate('Tofaş', 'Şahin', 1994, 180000, 'Klasik', 'Yaygın'),
  CarTemplate('Tofaş', 'Doğan SLX', 1996, 240000, 'Klasik', 'Yaygın'),
  CarTemplate('Fiat', 'Egea', 2018, 560000, 'Ekonomik', 'Yaygın'),
  CarTemplate('Renault', 'Clio', 2015, 410000, 'Ekonomik', 'Yaygın'),
  CarTemplate('Toyota', 'Corolla', 2012, 600000, 'Ekonomik', 'Yaygın'),
  CarTemplate('Honda', 'Civic', 2008, 520000, 'Ekonomik', 'Yaygın'),
  CarTemplate('Volkswagen', 'Golf 4', 2002, 430000, 'Ekonomik', 'Yaygın'),
  CarTemplate('Volkswagen', 'Passat', 2014, 850000, 'Aile', 'Yaygın'),
  CarTemplate('BMW', 'E36 320i', 1996, 420000, 'Koleksiyon', 'Nadir'),
  CarTemplate('BMW', 'E46 320i', 2001, 620000, 'Koleksiyon', 'Nadir'),
  CarTemplate('BMW', 'E60 520i', 2005, 850000, 'Lüks', 'Nadir'),
  CarTemplate('BMW', 'M3 E46', 2003, 2400000, 'Spor', 'Efsanevi'),
  CarTemplate('Mercedes', 'C200', 2000, 780000, 'Lüks', 'Yaygın'),
  CarTemplate('Mercedes', 'E200', 2004, 950000, 'Lüks', 'Nadir'),
  CarTemplate('Mercedes', '190E', 1991, 700000, 'Koleksiyon', 'Çok Nadir'),
  CarTemplate('Audi', 'A4', 2004, 690000, 'Aile', 'Yaygın'),
  CarTemplate('Audi', 'A6', 2010, 950000, 'Lüks', 'Yaygın'),
  CarTemplate('Audi', 'RS6', 2016, 4200000, 'Spor', 'Efsanevi'),
  CarTemplate('Nissan', 'GT-R', 2012, 5200000, 'Spor', 'Efsanevi'),
  CarTemplate('Toyota', 'Supra MK4', 1998, 6500000, 'Spor', 'Efsanevi'),
  CarTemplate('Ford', 'Transit', 2016, 620000, 'Ticari', 'Yaygın'),
  CarTemplate('Fiat', 'Doblo', 2017, 480000, 'Ticari', 'Yaygın'),
];

final List<String> requiredParts = [
  'Motor',
  'Şanzıman',
  'Kaput',
  'Sol Kapı',
  'Sağ Kapı',
  'Farlar',
  'Tampon',
  'Jant',
  'İç Döşeme',
  'Boya',
];

final List<String> partNames = [
  'Motor',
  'Şanzıman',
  'Kaput',
  'Sol Kapı',
  'Sağ Kapı',
  'Farlar',
  'Tampon',
  'Jant',
  'İç Döşeme',
  'Boya',
];

final List<String> customerNames = [
  'Ali',
  'Mehmet',
  'Hasan',
  'Galerici Kemal',
  'Aile Babası',
  'Koleksiyoncu Murat',
  'Öğrenci Emre',
  'Usta Rıza',
];

final List<String> customerTypes = [
  'Öğrenci',
  'Aile',
  'Galerici',
  'Koleksiyoncu',
  'Acil Alıcı',
];

final List<String> sellerTypes = [
  'Acil Satıcı',
  'Tok Satıcı',
  'Galerici',
  'Normal Satıcı',
];
