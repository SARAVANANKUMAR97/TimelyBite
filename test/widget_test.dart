import 'package:flutter_test/flutter_test.dart';
import 'package:timely_bite/core/widgets.dart';

void main() {
  test('rupees formats whole amounts', () {
    expect(rupees(189), '₹189');
    expect(rupees(-50), '-₹50');
  });
}
