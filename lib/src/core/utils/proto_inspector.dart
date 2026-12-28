/// Structural inspection of manually supplied protobuf wire bytes, no schema.
library;

import 'dart:typed_data';

/// A field occurrence: tag, wire type, and encoded value length only.
class ProtoField {
  const ProtoField(this.number,this.wireType,this.length);
  final int number,wireType,length;
  @override
  String toString()=> 'Field $number · wire $wireType · $length byte';
}

/// Strict bounded wire-format parser without guessing unknown field semantics.
class ProtoInspector {
  static List<ProtoField> inspect(Uint8List bytes) {
    if(bytes.length>65536) throw const FormatException('Protobuf terlalu besar.');
    var p=0;
    int varint() {
      var result=0;
      for(var i=0;i<10;i++){
        if(p>=bytes.length) throw const FormatException('Varint terpotong.');
        final value=bytes[p++];
        if(i==9&&value>1) throw const FormatException('Varint overflow.');
        result|=(value&0x7f)<<(7*i);
        if((value&128)==0) return result;
      }
      throw const FormatException('Varint panjang tidak valid.');
    }
    final fields=<ProtoField>[];
    while(p<bytes.length) {
      if(fields.length>=500) throw const FormatException('Terlalu banyak field.');
      final tag=varint(), number=tag>>3,wire=tag&7;
      if(number<1||number>0x1fffffff) throw const FormatException('Tag tidak valid.');
      var length=0;
      switch(wire){
        case 0:
          final start=p; varint(); length=p-start;
        case 1:
          length=8; p+=8;
        case 2:
          length=varint(); if(length<0||length>bytes.length-p) throw const FormatException('Panjang field tidak valid.'); p+=length;
        case 5:
          length=4;p+=4;
        default:
          throw const FormatException('Wire type tidak didukung (termasuk groups).');
      }
      if(p>bytes.length) throw const FormatException('Field terpotong.');
      fields.add(ProtoField(number,wire,length));
    }
    return fields;
  }
}
