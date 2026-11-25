enum RecordType {
  property('properties', 'property'),
  tenant('tenants', 'tenant'),
  payment('payments', 'payment');

  const RecordType(this.collection, this.label);
  final String collection, label;
}
