/// LZString decompression algorithm (decompressFromBase64)
/// Ported from the original JavaScript implementation.
class LZString {
  static const String _keyStrBase64 =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=';

  static final Map<String, int> _baseReverseDic = _buildBaseReverseDic();

  static Map<String, int> _buildBaseReverseDic() {
    final map = <String, int>{};
    for (var i = 0; i < _keyStrBase64.length; i++) {
      map[_keyStrBase64[i]] = i;
    }
    return map;
  }

  static String? decompressFromBase64(String input) {
    if (input.isEmpty) return '';
    return _decompress(input.length, 32, (index) {
      return _baseReverseDic[input[index]] ?? 0;
    });
  }

  static String? _decompress(
      int length, int resetValue, int Function(int index) getNextValue) {
    final dictionary = <int, String>{};
    int enlargeIn = 4;
    int dictSize = 4;
    int numBits = 3;
    String entry;
    final result = StringBuffer();
    String w;
    int bits, resb, maxpower, power;
    String c;

    var data = _Data(
      val: getNextValue(0),
      position: resetValue,
      index: 1,
    );

    for (var i = 0; i < 3; i++) {
      dictionary[i] = i.toString();
    }

    bits = 0;
    maxpower = 4; // Math.pow(2, 2)
    power = 1;
    while (power != maxpower) {
      resb = data.val & data.position;
      data.position >>= 1;
      if (data.position == 0) {
        data.position = resetValue;
        data.val = getNextValue(data.index++);
      }
      bits |= (resb > 0 ? 1 : 0) * power;
      power <<= 1;
    }

    switch (bits) {
      case 0:
        bits = 0;
        maxpower = 256; // Math.pow(2, 8)
        power = 1;
        while (power != maxpower) {
          resb = data.val & data.position;
          data.position >>= 1;
          if (data.position == 0) {
            data.position = resetValue;
            data.val = getNextValue(data.index++);
          }
          bits |= (resb > 0 ? 1 : 0) * power;
          power <<= 1;
        }
        c = String.fromCharCode(bits);
        break;
      case 1:
        bits = 0;
        maxpower = 65536; // Math.pow(2, 16)
        power = 1;
        while (power != maxpower) {
          resb = data.val & data.position;
          data.position >>= 1;
          if (data.position == 0) {
            data.position = resetValue;
            data.val = getNextValue(data.index++);
          }
          bits |= (resb > 0 ? 1 : 0) * power;
          power <<= 1;
        }
        c = String.fromCharCode(bits);
        break;
      case 2:
        return '';
      default:
        return null;
    }
    dictionary[3] = c;
    w = c;
    result.write(c);

    while (true) {
      if (data.index > length) return '';

      bits = 0;
      maxpower = 1 << numBits;
      power = 1;
      while (power != maxpower) {
        resb = data.val & data.position;
        data.position >>= 1;
        if (data.position == 0) {
          data.position = resetValue;
          data.val = getNextValue(data.index++);
        }
        bits |= (resb > 0 ? 1 : 0) * power;
        power <<= 1;
      }

      int cc;
      switch (cc = bits) {
        case 0:
          bits = 0;
          maxpower = 256;
          power = 1;
          while (power != maxpower) {
            resb = data.val & data.position;
            data.position >>= 1;
            if (data.position == 0) {
              data.position = resetValue;
              data.val = getNextValue(data.index++);
            }
            bits |= (resb > 0 ? 1 : 0) * power;
            power <<= 1;
          }
          dictionary[dictSize++] = String.fromCharCode(bits);
          cc = dictSize - 1;
          enlargeIn--;
          break;
        case 1:
          bits = 0;
          maxpower = 65536;
          power = 1;
          while (power != maxpower) {
            resb = data.val & data.position;
            data.position >>= 1;
            if (data.position == 0) {
              data.position = resetValue;
              data.val = getNextValue(data.index++);
            }
            bits |= (resb > 0 ? 1 : 0) * power;
            power <<= 1;
          }
          dictionary[dictSize++] = String.fromCharCode(bits);
          cc = dictSize - 1;
          enlargeIn--;
          break;
        case 2:
          return result.toString();
      }

      if (enlargeIn == 0) {
        enlargeIn = 1 << numBits;
        numBits++;
      }

      if (dictionary.containsKey(cc)) {
        entry = dictionary[cc]!;
      } else {
        if (cc == dictSize) {
          entry = w + w[0];
        } else {
          return null;
        }
      }
      result.write(entry);

      dictionary[dictSize++] = w + entry[0];
      enlargeIn--;

      if (enlargeIn == 0) {
        enlargeIn = 1 << numBits;
        numBits++;
      }

      w = entry;
    }
  }
}

class _Data {
  int val;
  int position;
  int index;

  _Data({required this.val, required this.position, required this.index});
}
