// SAMPLE DATA for the Home tab (prototype only).
// Replace these with real data from the backend / finance system later.

class UnitStage {
  const UnitStage(this.title, {this.date, this.done = false});
  final String title;
  final String? date;
  final bool done;
}

class ResidentUnit {
  const ResidentUnit({
    required this.code,
    required this.type,
    required this.area,
    required this.project,
    required this.stages,
  });
  final String code;
  final String type;
  final String area;
  final String project;
  final List<UnitStage> stages;

  int get completed => stages.where((s) => s.done).length;
  UnitStage? get current => stages.where((s) => !s.done).isEmpty
      ? null
      : stages.firstWhere((s) => !s.done);
}

enum BeachFlag { green, yellow, red }

class SeaConditions {
  const SeaConditions({
    required this.flag,
    required this.sunset,
    required this.uvIndex,
    required this.airTemp,
    required this.condition,
    required this.seaTemp,
    required this.waves,
    required this.wind,
    required this.swimming,
    required this.swimmingSafe,
  });
  final int airTemp;
  final String condition;
  final int seaTemp;
  final String waves;
  final String wind;
  final String swimming;
  final bool swimmingSafe;
  final BeachFlag flag;
  final String sunset;
  final int uvIndex;
}

class Installment {
  const Installment({
    required this.number,
    required this.total,
    required this.amount,
    required this.dueDate,
    required this.daysLeft,
    required this.paidPercent,
  });
  final int number;
  final int total;
  final String amount;
  final String dueDate;
  final int daysLeft;
  final double paidPercent;
}

const sampleUnit = ResidentUnit(
  code: 'Villa B-214',
  type: 'Standalone Villa',
  area: '310 m²',
  project: 'Swan Lake North Coast',
  stages: [
    UnitStage('Contract signed', date: 'Mar 2024', done: true),
    UnitStage('Under construction', date: 'Completed Aug 2026', done: true),
    UnitStage('Unit licensed', date: '12 Oct 2026', done: true),
    UnitStage('Electricity connected', date: '20 Nov 2026', done: true),
    UnitStage('Gas connected', date: 'Expected Dec 2026'),
    UnitStage('Ready for handover', date: 'Expected Jan 2027'),
  ],
);

const sampleSea = SeaConditions(
  airTemp: 24,
  condition: 'Sunny',
  seaTemp: 22,
  waves: 'Calm · 0.5 m',
  wind: 'NW 14 km/h',
  swimming: 'Safe to swim',
  swimmingSafe: true,
  flag: BeachFlag.green,
  sunset: '4:59 PM',
  uvIndex: 4,
);

const sampleInstallment = Installment(
  number: 9,
  total: 16,
  amount: 'EGP 425,000',
  dueDate: '15 Dec 2026',
  daysLeft: 17,
  paidPercent: 0.5,
);
