// =====================================================================
// PropertyItem  -  one piece of TSU property, as read from its QR code.
//
// Same field names as the C# backend (Models/Item.cs) and the OOP
// console prototype (Models/PropertyItem.cs), so the real app can later
// send these straight to POST /api/scans.
// =====================================================================

class PropertyItem {
  final String propertyNo;
  final String serialNo; // unique: the backend uses it to find the item
  final String propertyOwner;
  final String description;
  final String endUser;
  final String location;

  // "const" constructor + "final" fields = the object can't be changed
  // after it is created (same idea as { get; } only in C#).
  const PropertyItem({
    required this.propertyNo,
    required this.serialNo,
    required this.propertyOwner,
    required this.description,
    required this.endUser,
    required this.location,
  });

  /// Builds the text that would be printed inside the QR sticker.
  /// Format matches PipeQrParser in the console prototype:
  ///   PropertyNo=...|Description=...|SerialNo=...|EndUser=...|Location=...
  String toQrText() => [
        'PropertyNo=$propertyNo',
        'PropertyOwner=$propertyOwner',
        'Description=$description',
        'SerialNo=$serialNo',
        'EndUser=$endUser',
        'Location=$location',
      ].join('|');

  /// The reverse of toQrText(): turns QR text back into an item.
  /// In the real app, the camera package gives us this text.
  factory PropertyItem.fromQrText(String qrText) {
    final fields = <String, String>{};
    for (final part in qrText.split('|')) {
      final i = part.indexOf('='); // split on the FIRST "=" only
      if (i > 0) {
        fields[part.substring(0, i).trim().toLowerCase()] =
            part.substring(i + 1).trim();
      }
    }
    // Small helper: read a key, or "" if it is missing.
    String get(String key) => fields[key.toLowerCase()] ?? '';

    if (get('SerialNo').isEmpty) {
      throw const FormatException('QR code has no SerialNo.');
    }
    return PropertyItem(
      propertyNo: get('PropertyNo'),
      serialNo: get('SerialNo'),
      propertyOwner: get('PropertyOwner'),
      description: get('Description'),
      endUser: get('EndUser'),
      location: get('Location'),
    );
  }

  /// Label/value pairs in the order the detail card shows them.
  List<(String, String)> get displayFields => [
        ('Property No', propertyNo),
        ('Description', description),
        ('Serial No', serialNo),
        ('End User', endUser),
        ('Location', location),
        ('Property Owner', propertyOwner),
      ];
}
