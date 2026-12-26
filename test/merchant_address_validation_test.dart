import 'package:flutter_test/flutter_test.dart';
import 'package:zheergen_merchant_end/page/merchant/edit_address/merchant_address_validation.dart';

void main() {
  String? validate({
    String? province = '上海市',
    String? city = '上海市',
    String? district = '浦东新区',
    String? detailedAddress = '张江路 1 号 2 楼',
    double? longitude = 121.4737,
    double? latitude = 31.2304,
  }) {
    return MerchantAddressValidation.validate(
      province: province,
      city: city,
      district: district,
      detailedAddress: detailedAddress,
      longitude: longitude,
      latitude: latitude,
    );
  }

  group('店铺地址必填与区划', () {
    test('省市区、详细地址、有效经纬度都有时可以保存', () {
      expect(validate(), isNull);
    });

    test('省 / 市 / 区任一为空、null 或纯空白都不完整', () {
      for (final province in [null, '', '   ', '\u3000']) {
        expect(
          validate(province: province),
          MerchantAddressValidation.incompleteMessage,
          reason: 'province=$province',
        );
      }
      expect(validate(city: null), MerchantAddressValidation.incompleteMessage);
      expect(validate(city: '  '), MerchantAddressValidation.incompleteMessage);
      expect(
        validate(district: ''),
        MerchantAddressValidation.incompleteMessage,
      );
      expect(
        validate(district: '\t'),
        MerchantAddressValidation.incompleteMessage,
      );
    });

    test('区划前后空格不影响完整性判断', () {
      expect(validate(province: ' 上海市 '), isNull);
    });
  });

  group('详细地址规则与消费端一致', () {
    test('详细地址为空或 null 提示缺项', () {
      expect(
        validate(detailedAddress: ''),
        MerchantAddressValidation.incompleteMessage,
      );
      expect(
        validate(detailedAddress: null),
        MerchantAddressValidation.incompleteMessage,
      );
    });

    test('详细地址不裁剪、不限长度，纯空格和超长内容都放行', () {
      // 消费端只判 detailedAddress.isEmpty，不 trim、不校验长度。
      expect(validate(detailedAddress: ' '), isNull);
      expect(validate(detailedAddress: '  张江路 1 号  '), isNull);
      expect(validate(detailedAddress: '门牌号' * 200), isNull);
    });
  });

  group('经纬度规则', () {
    test('经度或纬度缺失、为 0 时视为还没定位', () {
      expect(
        validate(longitude: null),
        MerchantAddressValidation.incompleteMessage,
      );
      expect(
        validate(latitude: null),
        MerchantAddressValidation.incompleteMessage,
      );
      expect(
        validate(longitude: 0),
        MerchantAddressValidation.incompleteMessage,
      );
      expect(
        validate(latitude: 0),
        MerchantAddressValidation.incompleteMessage,
      );
    });

    test('负数坐标和合法边界值可用', () {
      expect(validate(longitude: -122.4194, latitude: -37.7749), isNull);
      expect(validate(longitude: 180, latitude: 90), isNull);
      expect(validate(longitude: -180, latitude: -90), isNull);
    });

    test('NaN、无穷值和越界坐标提示重新选择位置', () {
      const invalid = MerchantAddressValidation.invalidLocationMessage;
      expect(validate(longitude: double.nan), invalid);
      expect(validate(latitude: double.nan), invalid);
      expect(validate(longitude: double.infinity), invalid);
      expect(validate(latitude: double.negativeInfinity), invalid);
      expect(validate(longitude: 180.0001), invalid);
      expect(validate(longitude: -180.0001), invalid);
      expect(validate(latitude: 90.0001), invalid);
      expect(validate(latitude: -90.0001), invalid);
    });

    test('hasUsableCoordinates 与保存校验共用同一套判断', () {
      expect(
          MerchantAddressValidation.hasUsableCoordinates(121.4, 31.2), isTrue);
      expect(MerchantAddressValidation.hasUsableCoordinates(0, 31.2), isFalse);
      expect(MerchantAddressValidation.hasUsableCoordinates(121.4, 0), isFalse);
      expect(
          MerchantAddressValidation.hasUsableCoordinates(null, 31.2), isFalse);
      expect(
        MerchantAddressValidation.hasUsableCoordinates(double.nan, 31.2),
        isFalse,
      );
      expect(
        MerchantAddressValidation.hasUsableCoordinates(121.4, double.infinity),
        isFalse,
      );
      expect(MerchantAddressValidation.hasUsableCoordinates(180, 90), isTrue);
    });
  });
}
