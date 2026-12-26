import 'package:flutter_test/flutter_test.dart';
import 'package:zheergen_merchant_end/page/merchant/edit_profile/merchant_profile_validation.dart';

void main() {
  group('店铺名称校验', () {
    test('去掉首尾空白后 1–30 个字合法', () {
      expect(MerchantProfileValidation.validateName('  小满食堂  '), isNull);
      expect(MerchantProfileValidation.validateName('店'), isNull);
      expect(MerchantProfileValidation.validateName('店' * 30), isNull);
      expect(MerchantProfileValidation.normalizeName('  小满食堂  '), '小满食堂');
    });

    test('只有空白视为空名称', () {
      expect(MerchantProfileValidation.validateName(''), '店铺名称不能为空');
      expect(MerchantProfileValidation.validateName('   '), '店铺名称不能为空');
    });

    test('超过 30 个字提示长度限制（emoji 按一个字算）', () {
      expect(MerchantProfileValidation.validateName('店' * 31), '店铺名称最多 30 个字');
      expect(MerchantProfileValidation.validateName('😀' * 30), isNull);
      expect(MerchantProfileValidation.validateName('😀' * 31), '店铺名称最多 30 个字');
    });

    test('不允许换行、制表符等控制字符', () {
      expect(
        MerchantProfileValidation.validateName('小满\n食堂'),
        '店铺名称不能包含控制字符',
      );
      expect(
        MerchantProfileValidation.validateName('小满\t食堂'),
        '店铺名称不能包含控制字符',
      );
    });
  });

  group('联系电话校验', () {
    test('手机号可带空格、横线、+86 或 86 前缀', () {
      for (final phone in <String>[
        '13800138000',
        '138 0013 8000',
        '138-0013-8000',
        '+8613800138000',
        '+86 138-0013-8000',
        '8613800138000',
      ]) {
        expect(
          MerchantProfileValidation.validatePhone(phone),
          isNull,
          reason: phone,
        );
      }
      expect(
        MerchantProfileValidation.normalizePhone('+86 138-0013-8000'),
        '+8613800138000',
      );
    });

    test('支持带区号的座机和 400 / 800 号码', () {
      for (final phone in <String>[
        '01012345678',
        '021-12345678',
        '0571 8888 6666',
        '0755-12345678',
        '4001234567',
        '400-123-4567',
        '8001234567',
      ]) {
        expect(
          MerchantProfileValidation.validatePhone(phone),
          isNull,
          reason: phone,
        );
      }
    });

    test('空号码或非法号码给出对应提示', () {
      expect(MerchantProfileValidation.validatePhone(''), '联系电话不能为空');
      expect(MerchantProfileValidation.validatePhone('  - '), '联系电话不能为空');
      for (final phone in <String>[
        '12345',
        '12800138000', // 手机第二位不能是 2
        '1380013800', // 少一位
        '138001380001', // 多一位
        '10086',
        '400123456', // 少一位
        '+1 415 555 2671',
        'abc13800138000',
      ]) {
        expect(
          MerchantProfileValidation.validatePhone(phone),
          '联系电话格式不正确',
          reason: phone,
        );
      }
    });

    test('和已保存号码等价时视为未修改（排版不同、老的脏数据都不拦）', () {
      expect(
        MerchantProfileValidation.isPhoneUnchanged(
          '138 0013 8000',
          '13800138000',
        ),
        isTrue,
      );
      expect(
        MerchantProfileValidation.isPhoneUnchanged(' 暂无 ', '暂无'),
        isTrue,
      );
      expect(
        MerchantProfileValidation.isPhoneUnchanged(
          '13800138001',
          '13800138000',
        ),
        isFalse,
      );
      expect(
        MerchantProfileValidation.isPhoneUnchanged('13800138000', '暂无'),
        isFalse,
      );
    });
  });
}
