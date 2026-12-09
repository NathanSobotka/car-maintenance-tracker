/// Starting values for a new car's maintenance schedule. These are generic,
/// not the manufacturer's numbers for any car, and the app labels them
/// "Starting value, check your owner's manual" until the user changes them.
///
/// Each entry is (service, miles, months). Null means that measure is not
/// used. Names match the Add service list, so a logged service counts.
const List<(String, int?, int?)> defaultSchedule = [
  ('Oil change', 5000, 6),
  ('Tire rotation', 5000, 6),
  ('Engine air filter', 15000, 12),
  ('Cabin air filter', 15000, 12),
  ('Brake fluid', 30000, 24),
  ('Coolant', 60000, 60),
  ('Transmission fluid', 60000, 60),
  ('Spark plugs', 60000, 60),
  ('Wiper blades', null, 12),
];
