/// Injectable clock. All business code reads time from here so behaviour is
/// testable and the timestamp is always taken from the device clock in UTC.
abstract class Clock {
  DateTime nowUtc();
}

class SystemClock implements Clock {
  const SystemClock();
  @override
  DateTime nowUtc() => DateTime.now().toUtc();
}

class FixedClock implements Clock {
  DateTime current;
  FixedClock(DateTime utc) : current = utc.toUtc();
  @override
  DateTime nowUtc() => current;
  void advance(Duration d) => current = current.add(d);
}
