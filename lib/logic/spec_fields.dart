/// Where a spec value came from. Shown next to every value (CLAUDE.md: do not
/// guess facts about a vehicle, and show where each value came from).
enum SpecSource {
  vin('vin', 'From VIN'),
  epa('epa', 'From EPA'),
  user('user', 'You added it');

  const SpecSource(this.key, this.label);

  final String key;
  final String label;

  static SpecSource fromKey(String key) =>
      SpecSource.values.firstWhere((s) => s.key == key, orElse: () => user);
}

/// The groups on the specs card, in the order DESIGN.md lists them.
enum SpecGroup {
  engine('Engine'),
  transmission('Transmission and drive'),
  fuel('Fuel economy'),
  capacities('Capacities'),
  tires('Tires and wheels'),
  lights('Lights and wipers'),
  filters('Filters'),
  battery('Battery'),
  dimensions('Dimensions and weight');

  const SpecGroup(this.label);

  final String label;
}

/// One spec the app knows how to hold. [lookup] says whether a service can fill
/// it. Everything else (oil, tires, wipers, filters, battery) has no reliable
/// free source, so it is typed in from the owner's manual.
enum SpecField {
  engineSize(SpecGroup.engine, 'Engine size', lookup: true, hint: '2.5 L'),
  cylinders(SpecGroup.engine, 'Cylinders', lookup: true, hint: '4'),
  enginePower(SpecGroup.engine, 'Power', lookup: true, hint: '170 hp'),
  fuelType(SpecGroup.engine, 'Fuel type', lookup: true, hint: 'Gasoline'),
  oilType(SpecGroup.engine, 'Oil type', hint: '0W-20 synthetic'),
  oilCapacity(SpecGroup.engine, 'Oil capacity', hint: '4.8 qt with filter'),
  transmission(SpecGroup.transmission, 'Transmission',
      lookup: true, hint: 'Continuously variable (CVT)'),
  driveType(SpecGroup.transmission, 'Drive', lookup: true, hint: 'All-wheel drive'),
  mpgCity(SpecGroup.fuel, 'City', lookup: true, hint: '26 mpg'),
  mpgHighway(SpecGroup.fuel, 'Highway', lookup: true, hint: '33 mpg'),
  mpgCombined(SpecGroup.fuel, 'Combined', lookup: true, hint: '29 mpg'),
  coolantCapacity(SpecGroup.capacities, 'Coolant', hint: '7.1 qt'),
  transmissionFluid(SpecGroup.capacities, 'Transmission fluid', hint: 'NS-3'),
  tireSize(SpecGroup.tires, 'Tire size', hint: '225/65R17'),
  tirePressure(SpecGroup.tires, 'Tire pressure', hint: '33 psi'),
  wiperSizes(SpecGroup.lights, 'Wiper blades', hint: '26 in and 16 in'),
  bulbTypes(SpecGroup.lights, 'Bulbs', hint: 'H11 low beam'),
  engineAirFilter(SpecGroup.filters, 'Engine air filter', hint: 'Part number'),
  cabinAirFilter(SpecGroup.filters, 'Cabin air filter', hint: 'Part number'),
  oilFilter(SpecGroup.filters, 'Oil filter', hint: 'Part number'),
  batterySize(SpecGroup.battery, 'Battery', hint: 'Group 35'),
  bodyClass(SpecGroup.dimensions, 'Body', lookup: true, hint: 'Sport utility'),
  weightRating(SpecGroup.dimensions, 'Weight rating (GVWR)',
      lookup: true, hint: '4,500 lb');

  const SpecField(this.group, this.label, {this.lookup = false, required this.hint});

  final SpecGroup group;
  final String label;

  /// A service can fill this one in.
  final bool lookup;

  /// An example shown in the field, never saved as a value.
  final String hint;

  static SpecField? fromName(String name) {
    for (final f in SpecField.values) {
      if (f.name == name) return f;
    }
    return null;
  }
}
