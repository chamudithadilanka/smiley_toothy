// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dental_health_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class DentalHealthRecordAdapter extends TypeAdapter<DentalHealthRecord> {
  @override
  final int typeId = 3;

  @override
  DentalHealthRecord read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return DentalHealthRecord(
      dateKey: fields[0] as String,
      morningBrushed: fields[1] as bool,
      nightBrushed: fields[2] as bool,
      brushingDuration: fields[3] as int,
      flossed: fields[4] as bool,
      healthScore: fields[5] as double,
      riskLevel: fields[6] as String,
      recommendations: (fields[7] as List).cast<String>(),
    );
  }

  @override
  void write(BinaryWriter writer, DentalHealthRecord obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.dateKey)
      ..writeByte(1)
      ..write(obj.morningBrushed)
      ..writeByte(2)
      ..write(obj.nightBrushed)
      ..writeByte(3)
      ..write(obj.brushingDuration)
      ..writeByte(4)
      ..write(obj.flossed)
      ..writeByte(5)
      ..write(obj.healthScore)
      ..writeByte(6)
      ..write(obj.riskLevel)
      ..writeByte(7)
      ..write(obj.recommendations);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DentalHealthRecordAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class DentalHealthProfileAdapter extends TypeAdapter<DentalHealthProfile> {
  @override
  final int typeId = 4;

  @override
  DentalHealthProfile read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return DentalHealthProfile(
      overallScore: fields[0] as double,
      streakDays: fields[1] as int,
      totalBrushingDays: fields[2] as int,
      averageScore: fields[3] as double,
      riskLevel: fields[4] as String,
      topRecommendations: (fields[5] as List).cast<String>(),
      lastUpdated: fields[6] as DateTime?,
      categoryScores: (fields[7] as Map?)?.cast<String, double>(),
    );
  }

  @override
  void write(BinaryWriter writer, DentalHealthProfile obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.overallScore)
      ..writeByte(1)
      ..write(obj.streakDays)
      ..writeByte(2)
      ..write(obj.totalBrushingDays)
      ..writeByte(3)
      ..write(obj.averageScore)
      ..writeByte(4)
      ..write(obj.riskLevel)
      ..writeByte(5)
      ..write(obj.topRecommendations)
      ..writeByte(6)
      ..write(obj.lastUpdated)
      ..writeByte(7)
      ..write(obj.categoryScores);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DentalHealthProfileAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
