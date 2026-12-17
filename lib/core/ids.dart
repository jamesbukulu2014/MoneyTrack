int _counter = 0;

String newId(String prefix) {
  _counter += 1;
  return '$prefix-${DateTime.now().microsecondsSinceEpoch}-$_counter';
}
